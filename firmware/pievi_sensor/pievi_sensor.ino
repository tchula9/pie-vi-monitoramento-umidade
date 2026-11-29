#include <WiFi.h>
#include <WiFiMulti.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Wire.h>
#include <Adafruit_BME280.h>
#include <LittleFS.h>
#include <time.h>
#include "secrets.h"

#define PIN_SDA 21
#define PIN_SCL 22
#define PIN_LED 2

const uint32_t INTERVALO_MS = 60000;
const char* ARQ_BUFFER = "/buffer.txt";
const size_t BUFFER_MAX = 512 * 1024;

enum Envio { ENVIADO, TENTAR_DEPOIS, DESCARTAR };

Adafruit_BME280 bme;
WiFiClientSecure tls;
WiFiMulti wifiMulti;
bool temFlash = false;
uint32_t ultimaLeitura = 0;
uint32_t ultimaTentativaWiFi = 0;
bool estavaOnline = false;

uint8_t lerChipId(uint8_t endereco) {
  Wire.beginTransmission(endereco);
  Wire.write(0xD0);
  if (Wire.endTransmission() != 0) return 0;
  if (Wire.requestFrom(endereco, (uint8_t)1) != 1) return 0;
  return Wire.read();
}

void iniciarSensor() {
  const uint8_t enderecos[] = {0x76, 0x77};
  for (uint8_t e : enderecos) {
    if (lerChipId(e) == 0x60 && bme.begin(e, &Wire)) {
      bme.setSampling(Adafruit_BME280::MODE_FORCED,
                      Adafruit_BME280::SAMPLING_X1, Adafruit_BME280::SAMPLING_X1, Adafruit_BME280::SAMPLING_X1,
                      Adafruit_BME280::FILTER_OFF);
      Serial.printf("BME280 pronto no endereço 0x%02X\n", e);
      return;
    }
  }
  Serial.println("BME280 não encontrado. Confira os fios e os pinos SDA/SCL.");
  while (true) delay(1000);
}

bool horaValida() { return time(nullptr) > 1700000000; }

Envio enviar(const String& leitura) {
  if (WiFi.status() != WL_CONNECTED) return TENTAR_DEPOIS;
  String corpo = "{\"p_key\":\"" DEVICE_KEY "\"," + leitura.substring(1);
  HTTPClient http;
  http.begin(tls, SUPABASE_URL "/rest/v1/rpc/ingest_reading");
  http.addHeader("apikey", SUPABASE_KEY);
  http.addHeader("Content-Type", "application/json");
  http.setTimeout(10000);
  int codigo = http.POST(corpo);
  if (codigo >= 400) Serial.printf("Servidor recusou (%d): %s\n", codigo, http.getString().c_str());
  http.end();
  if (codigo >= 200 && codigo < 300) return ENVIADO;
  if (codigo < 0 || codigo >= 500 || codigo == 429) return TENTAR_DEPOIS;
  return DESCARTAR;
}

void guardar(const String& leitura) {
  if (!temFlash) return;
  File f = LittleFS.open(ARQ_BUFFER, FILE_APPEND);
  if (!f) return;
  if (f.size() < BUFFER_MAX) {
    f.println(leitura);
    Serial.println("Sem conexão: leitura guardada na flash");
  } else {
    Serial.println("Buffer cheio: leitura descartada");
  }
  f.close();
}

void esvaziarBuffer() {
  if (!temFlash || !LittleFS.exists(ARQ_BUFFER)) return;
  File f = LittleFS.open(ARQ_BUFFER, FILE_READ);
  if (!f) return;
  unsigned enviadas = 0;
  while (f.available()) {
    String linha = f.readStringUntil('\n');
    linha.trim();
    if (linha.isEmpty()) continue;
    if (enviar(linha) == TENTAR_DEPOIS) {
      f.close();
      Serial.println("Falha ao reenviar o buffer; tenta de novo depois");
      return;
    }
    enviadas++;
  }
  f.close();
  LittleFS.remove(ARQ_BUFFER);
  Serial.printf("%u leituras guardadas foram reenviadas\n", enviadas);
}

void medirEEnviar() {
  if (!horaValida()) {
    Serial.println("Aguardando a hora da internet (NTP)...");
    return;
  }
  if (!bme.takeForcedMeasurement()) {
    Serial.println("Falha na leitura do sensor");
    return;
  }
  float t = bme.readTemperature();
  float ur = bme.readHumidity();
  if (isnan(t) || isnan(ur)) {
    Serial.println("Leitura inválida");
    return;
  }
  char buf[80];
  snprintf(buf, sizeof buf, "{\"p_ts\":%lld,\"p_t\":%.2f,\"p_ur\":%.2f}", (long long)time(nullptr), t, ur);
  String leitura(buf);
  Serial.println(leitura);
  Envio r = enviar(leitura);
  if (r == ENVIADO) Serial.println("Enviada ao servidor");
  else if (r == TENTAR_DEPOIS) guardar(leitura);
}

void setup() {
  Serial.begin(115200);
  pinMode(PIN_LED, OUTPUT);
  delay(1000);
  Wire.begin(PIN_SDA, PIN_SCL);
  iniciarSensor();

  temFlash = LittleFS.begin(true);
  if (!temFlash) Serial.println("Falha ao abrir a flash: leituras sem conexão não serão guardadas");

  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  wifiMulti.addAP(WIFI_SSID, WIFI_SENHA);
  wifiMulti.addAP(WIFI2_SSID, WIFI2_SENHA);
  configTime(0, 0, "a.st1.ntp.br", "pool.ntp.org");
  tls.setCACert(CA_CERT);
  wifiMulti.run();
}

void loop() {
  if (WiFi.status() != WL_CONNECTED && millis() - ultimaTentativaWiFi >= 10000) {
    ultimaTentativaWiFi = millis();
    wifiMulti.run();
  }
  bool online = WiFi.status() == WL_CONNECTED && horaValida();
  digitalWrite(PIN_LED, online || (millis() / (WiFi.status() == WL_CONNECTED ? 1000 : 150)) % 2);
  if (online && !estavaOnline) {
    Serial.printf("Wi-Fi conectado em %s (sinal %d dBm)\n", WiFi.SSID().c_str(), WiFi.RSSI());
    esvaziarBuffer();
  }
  estavaOnline = online;
  if (ultimaLeitura == 0 || millis() - ultimaLeitura >= INTERVALO_MS) {
    ultimaLeitura = millis();
    medirEEnviar();
  }
  delay(50);
}
