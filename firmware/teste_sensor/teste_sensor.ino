#include <Wire.h>
#include <Adafruit_BME280.h>

#define PIN_SDA 21
#define PIN_SCL 22

Adafruit_BME280 bme;

uint8_t lerChipId(uint8_t endereco) {
  Wire.beginTransmission(endereco);
  Wire.write(0xD0);
  if (Wire.endTransmission() != 0) return 0;
  if (Wire.requestFrom(endereco, (uint8_t)1) != 1) return 0;
  return Wire.read();
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  Wire.begin(PIN_SDA, PIN_SCL);

  const uint8_t enderecos[] = {0x76, 0x77};
  for (uint8_t e : enderecos) {
    uint8_t id = lerChipId(e);
    if (id == 0) continue;
    Serial.printf("Encontrado no endereço 0x%02X, chip 0x%02X\n", e, id);
    if (id == 0x58) {
      Serial.println("ATENÇÃO: é um BMP280. Ele NÃO mede umidade. Peça troca por um BME280.");
    } else if (id == 0x60 && bme.begin(e, &Wire)) {
      Serial.println("OK: é um BME280 (mede umidade e temperatura).");
      return;
    }
  }
  Serial.println("Nenhum BME280 encontrado. Confira os 4 fios e os pinos SDA/SCL no topo do código.");
  while (true) delay(1000);
}

void loop() {
  Serial.printf("Temperatura: %.2f °C   Umidade: %.2f %%\n", bme.readTemperature(), bme.readHumidity());
  delay(2000);
}
