# Diário de desenvolvimento — PIE VI

**Projeto:** Monitoramento de umidade e condensação no armazém de papéis da Mega Paper com IoT e aplicativo móvel
**Autor:** Wesley Dos Santos Machado — Engenharia de Computação, EC8, Setrem, 2026
**Parceiro de extensão:** Mega Paper Ltda - ME (São José do Inhacorá/RS)

Registro cronológico do que foi feito, dos problemas encontrados e de como foram resolvidos. Serve de base para o Capítulo 3 (Resultados). As evidências (prints e fotos) estão na pasta [`evidencias/`](evidencias/).

---

## Resumo do andamento

| Parte | Situação |
|---|---|
| Relatório final | [`PIE_VI_Relatorio_Final.docx`](PIE_VI_Relatorio_Final.docx): Caps. 1 e 2 atualizados e Cap. 3 escrito (27/11); falta completar a 3.6 após a instalação |
| Capítulos 1 e 2 (versão da pré-banca) | Entregues; mantidos sem alteração em `PIE_VI_Capitulos_1_e_2.docx` |
| Pré-banca | Apresentada em 17/10 |
| Aplicativo (Flutter) | Pronto e ligado ao servidor: login, painel, histórico estilo Grafana, alertas, registro opcional da ação, limite e push. APK testado no Android (26/11) |
| Dispositivo (ESP32 + BME280) | Montado na protoboard e medindo (17/11) |
| Envio dos dados | HTTPS para o Supabase. Na bancada: 1.002 leituras de 26/11 15:42 a 27/11 08:24, sem falha. Firmware com a rede do armazém gravado em 27/11 |
| Servidor | Supabase criado, protegido e testado (26/11); LARCC não será usado |
| Operação no armazém | Remarcar com a Mega Paper |
| Testes | T2, T3 e T4 feitos na bancada (26 e 27/11, incluindo um alerta real com chuva); T1 e o teste do buffer sem internet pendentes |
| Documentação técnica completa | [`Documentacao_Tecnica_PIE_VI.pdf`](Documentacao_Tecnica_PIE_VI.pdf) (também em HTML) |

---

## Registro por data

### 14/10/2026 — Escopo confirmado
- **1 ponto de medição**, com ESP32 e sensor BME280 (umidade relativa e temperatura do ar).
- Sem sensor de temperatura de superfície. O ponto de orvalho é calculado e mostrado como referência, e o alerta é disparado pela UR acima do limite.
- Testes previstos: **T1** comparação com higrômetro, **T2** envio e registro das leituras, **T3** disparo do alerta, **T4** registro da ação no aplicativo.

### 16 a 17/10/2026 — Capítulos 1 e 2 e pré-banca
- Arquivo `PIE_VI_Capitulos_1_e_2.docx` (26 referências, Capítulo 2 com 6 seções).
- Slides `PIE_VI_Pre-banca_Capitulos_1_e_2.pptx` e `Guia_Apresentacao_Pre-banca.docx`.
- Pré-banca apresentada em 17/10.

### 20/10/2026 — Aplicativo, fases 1 a 3
- Flutter com arquitetura em camadas por funcionalidade e gerenciamento de estado com `flutter_bloc`.
- **Login** com mínimo de dados pessoais (LGPD: só nome e e-mail).
- **Painel:** UR, temperatura, ponto de orvalho (fórmula de Magnus), status Normal/Atenção/Crítico com cor, ícone e texto, horário da última leitura, cache para uso sem internet.
- **Histórico:** gráficos de UR e de temperatura/ponto de orvalho (separados, por terem unidades diferentes), filtros de 24 h, 7 dias, período da operação e intervalo personalizado, tabela paginada e exportação em PDF e CSV.
- **Limite de UR:** 50 %, com aviso a partir de 46 % (definido pelo autor).
- Funciona com dados simulados enquanto o servidor não existe.
- 16 testes automáticos passando; testado no emulador Android.

### 04/11/2026 — Ajustes no documento
- Quadro 3: limite de UR preenchido (50 %, aviso a partir de 46 %; fonte: recomendação dos fabricantes, AVERY DENNISON, 2026).
- Corrigida uma página quase em branco após a capa: o ano "2026" da capa passava para a página seguinte.

### 17/11/2026 — Hardware: compra, montagem e primeiro teste

**Peças** (compradas no Mercado Livre em 12/11; evidência `01`):

| Item | Valor |
|---|---|
| ESP32 DevKit (ESP32-WROOM-32, 30 pinos, USB-C, chip USB-serial CP2102) | R$ 43,89 |
| Protoboard 830 pontos | R$ 19,00 |
| Kit de jumpers macho-macho | R$ 26,32 |
| Módulo sensor BME280 | R$ 80,00 (com frete) |

**Programas usados:** Arduino IDE 2.3.11; pacote de placas *esp32 by Espressif Systems* 3.3.12; bibliotecas *Adafruit BME280 Library* e *PubSubClient* 2.8.0; driver *CP210x Universal Windows Driver* (Silicon Labs).

**Montagem** (guia em [`montagem/`](montagem/); evidência `05`):

| Fio | ESP32 | BME280 |
|---|---|---|
| Vermelho | 3V3 | VIN |
| Preto | GND | GND |
| Branco/cinza | D21 | SDA |
| Branco/cinza | D22 | SCL |

- Comunicação I2C nos pinos padrão do ESP32 (D21 = SDA, D22 = SCL).
- Sensor alimentado em 3,3 V e colocado na outra ponta da protoboard, longe do ESP32, para que o calor da placa não altere a medição.

**Problemas encontrados e soluções**

| Problema | Causa | Solução |
|---|---|---|
| A Arduino IDE só mostrava a porta COM1 | Windows sem driver para o chip CP2102 (aparecia com erro no Gerenciador de Dispositivos) | Instalado o driver oficial CP210x da Silicon Labs; a placa passou a aparecer como **COM3** (evidência `03`) |
| Placa errada na lista da IDE | Estava instalado o pacote *Arduino ESP32 Boards*, que serve só para o Arduino Nano ESP32 | Instalado o pacote *esp32 by Espressif Systems* e escolhida a placa **ESP32 Dev Module** |
| Bibliotecas ausentes na compilação | *Adafruit BME280* e *PubSubClient* não instaladas | Instaladas pelo gerenciador de bibliotecas |
| Pinos do BME280 vieram soltos | O módulo vem com a barra de pinos separada (evidência `04`) | Barra de pinos soldada no módulo |
| Guia inicial feito para placa de 38 pinos | O modelo comprado é o de 30 pinos | Imagens, código e tabela de ligação refeitos para a placa de 30 pinos |

**Primeiro teste do sensor** — programa `teste_sensor` (evidências `06` e `07`):
- Gravação concluída com verificação ("Hash of data verified").
- Leituras no Monitor Serial às 20:11, em ambiente interno: **27,8 °C e 59 % de UR**, atualizando a cada 2 s.
- O programa só imprime as leituras depois de identificar o chip como BME280 (código 0x60). Isso confirma o sensor e a ligação I2C.

**Código do dispositivo** (pasta `montagem/firmware/`, compilado sem erros):
- `teste_sensor`: lê só o sensor, sem Wi-Fi.
- `pievi_sensor`: a cada 60 s mede UR e temperatura e publica por MQTT com TLS no tópico `megapaper/armazem/ponto1/leituras`, com horário obtido por NTP (formato `{"ts":…,"t":…,"ur":…}`). Sem conexão, guarda as leituras na memória flash e reenvia depois. Usa o modo "forçado" do sensor para reduzir o autoaquecimento.

### 26/11/2026 — Servidor na nuvem (Supabase) no lugar do LARCC
**Decisão do autor:** não usar o LARCC. O servidor passou a ser o **Supabase** (plano gratuito, região São Paulo), e o ESP32 passou a enviar por **HTTPS** em vez de MQTT. *Confirmar a mudança com o professor e justificá-la no Capítulo 3, já que o roteiro cita o LARCC e o Capítulo 1 descreve MQTT.*

**Limite de UR alterado pelo autor para 55 %**, com aviso a partir de 51 % (margem de 4 pontos mantida).

**O que foi criado** (script em [`servidor/supabase_esquema.sql`](servidor/supabase_esquema.sql)):

| Item | Função |
|---|---|
| Tabela `readings` | Leituras; o horário da medição é a chave, então leitura reenviada não duplica; ponto de orvalho calculado pelo banco (Magnus) |
| Tabela `settings` | Limite de UR (55 %) e margem de aviso (4 pontos) |
| Tabela `alerts` | Alertas e ação registrada (ação, observação, "foi útil?", quem e quando) |
| Tabela `push_tokens` | Celulares que recebem notificação |
| Tabela `device_keys` | Hash SHA-256 da chave do ESP32 |
| Função `ingest_reading` | Única forma de gravar leituras: confere a chave do dispositivo, o horário (até 30 dias atrás, nada no futuro) e a faixa dos valores |
| Gatilho `on_reading` | Cria o alerta quando a UR chega ao limite (um aberto por vez, no máximo um por hora; leituras antigas do buffer não alertam) |
| Funções `register_action` e `set_humidity_limit` | Registro da ação (T4) e mudança do limite, só para usuários logados |

**Segurança:** RLS ligado em todas as tabelas; sem login não se lê nada; ninguém grava direto nas tabelas; HTTPS com verificação do certificado do servidor no ESP32 (autoridades GlobalSign Root CA e ISRG Root X1).

**Testes feitos no servidor:**

| Teste | Resultado |
|---|---|
| Leitura com chave certa | Gravada (HTTP 204) |
| Mesma leitura enviada duas vezes | Gravada uma vez só |
| Ponto de orvalho para 20 °C e 60 % | 12,0 °C (igual ao app) |
| UR de 60 % (acima de 55 %) | Um alerta criado |
| Chave errada | Recusada (HTTP 403) |
| Leitura com horário no futuro | Recusada |
| UR de 150 % | Recusada |
| Leitura das tabelas sem login | Lista vazia |
| Verificação do certificado HTTPS com as autoridades do ESP32 | OK |

Os dados de teste foram apagados depois.

**Programa do ESP32 (`pievi_sensor`) reescrito para HTTPS** e compilado sem erros (83 % da memória): a cada 60 s envia `{p_ts, p_t, p_ur}` ao servidor; sem internet guarda na flash e reenvia ao reconectar; leitura recusada pelo servidor (dado inválido) não é reenviada.

### 26/11/2026 — Gráficos do app no estilo do Grafana
A pedido do autor, o histórico do app passou a imitar o painel **Time series** do Grafana. Os comportamentos foram conferidos na documentação oficial do Grafana (modos de tooltip, legenda em tabela com cálculos, limiares, gradiente de opacidade, "clicar e arrastar para dar zoom" e "duplo clique para afastar").

| Grafana | No app |
|---|---|
| Painel escuro, linha fina, preenchimento com gradiente | Painéis escuros (cores do tema escuro do Grafana), linha de 1,5 px e gradiente sob a linha |
| Limiares (thresholds) | Faixas verde / amarela / vermelha na UR e linhas tracejadas "Aviso 51 %" e "Limite 55 %" |
| Tooltip modo "All" | Toque mostra linha vertical, horário e valor de cada série no mesmo instante |
| Legenda em tabela | Mín, Máx, Média e Atual por série |
| Arrastar para dar zoom / duplo clique para afastar | Arrastar no gráfico seleciona o trecho; toque duplo dobra o intervalo |
| Seletor de tempo | Botões 1 h, 6 h, 24 h, 7 dias, Personalizado, e ‹ › para andar no tempo |

- Cores das séries (UR azul, temperatura laranja, ponto de orvalho roxo tracejado) validadas para daltonismo e contraste no fundo escuro; verde/amarelo/vermelho ficam só para os limites.
- O período fixo "Operação 01–14/11" foi retirado (as datas mudaram).
- **Problema → solução:** o arraste para zoom não funcionava porque o componente de gráfico (fl_chart) captura o gesto antes; a seleção passou a usar os próprios eventos de toque do gráfico, guardando o ponto onde o dedo encostou. O toque duplo foi resolvido da mesma forma (dois toques em menos de 300 ms).
- Testado no navegador (evidências `2026-11-26_01` e `02`): zoom por arraste e toque duplo funcionando; 17 testes automáticos passando.

### 26/11/2026 — Notificações (Firebase) e registro da ação opcional
- **Decisão do autor:** o app fica só com o essencial e **registrar a ação é opcional**. A regra do alerta mudou: um alerta novo sempre que a UR chega ao limite, **no máximo um por hora**, com ou sem resposta (antes, um alerta sem resposta bloqueava os próximos). Testado: duas leituras seguidas acima do limite geraram um alerta só.
- **Firebase** (plano gratuito Spark): projeto `pie-vi-megapaper`, app Android `br.setrem.pievi.pie_vi_app` registrado, `google-services.json` colocado no app. Analytics, Gemini e o programa de desenvolvedores do Google foram desligados (não são necessários).
- **Envio do push:** função `send-alert` no Supabase ([`servidor/send-alert/index.ts`](servidor/send-alert/index.ts)), chamada por um gatilho a cada alerta novo; usa a API HTTP v1 do Firebase Cloud Messaging; remove sozinha os celulares com token inválido.
- **Segurança:** a chave da conta de serviço do Firebase fica só no Vault do Supabase (cofre criptografado), foi enviada direto do arquivo para o servidor e a cópia local foi apagada; a função recusa chamadas sem o segredo do gatilho (testado: HTTP 403).
- **Problema → solução:** o download pelo navegador embutido não ficava salvo (o arquivo temporário era apagado); os arquivos foram copiados no momento em que apareceram.

### 26/11/2026 — Primeiras leituras reais no servidor
- Programa `pievi_sensor` (HTTPS) gravado no ESP32 às 15:42, com o Wi-Fi da casa do autor (teste de bancada).
- **Primeira leitura recebida:** 26/11 15:42:49 — UR 50,61 %, 25,86 °C, ponto de orvalho 14,8 °C (calculado pelo servidor); chegou ao servidor 3 s depois. A seguinte chegou às 15:43:49 (intervalo de 60 s confirmado).
- **Problema → solução:** a Arduino IDE não compilava mais ("can't create ... pievi_sensor.ino.cpp.o" e "cannot find -lxtensa"). Causa: o pacote do ESP32 foi atualizado para a versão 3.3.13, cujo compilador não aceita o acento da pasta do usuário do Windows ("Dabar Informática"). Junção e nome curto do Windows não resolveram (as ferramentas convertem de volta para o caminho com acento). Solução: cópia das ferramentas do Arduino (8 GB) para `C:\a15`, sem acento; compilação (85 % da memória, cerca de 3 min) e envio para a placa feitos pela linha de comando (`arduino-cli`).

### 26/11/2026 — App ligado ao servidor e teste de bancada do alerta (T3/T4)
- O app passou a usar o servidor real: login (Supabase Auth), painel, histórico agrupado em intervalos (média por intervalo, no máximo ~300 pontos por consulta), aba **Alertas** com contador de pendentes e registro **opcional** da ação, e alteração do limite pelo painel (botão no quadro de status). Notificações por Firebase no Android. 17 testes automáticos passando.
- **Segurança:** só quem está na lista de membros vê os dados, mesmo que alguém crie uma conta sozinho. Criada uma **conta de teste** (pelo painel do Supabase); as contas do autor e do gestor ficam para 28/11.
- **Teste de bancada (na casa do autor, Wi-Fi doméstico):**

| Hora | O que foi feito | Resultado |
|---|---|---|
| 15:42–15:58 | ESP32 enviando a cada 60 s | 17 leituras seguidas, sem falha; UR 49,8–50,7 %, ~25,8 °C |
| 15:57 | Login no app (navegador) com a conta de teste | Painel com a leitura real (50,1 %, 25,8 °C, Td 14,7 °C) e histórico com os dados reais |
| 15:58 | Limite baixado para 45 % pelo app (para forçar o alerta) | Painel passou para "Crítico" |
| 15:58:49 | Leitura de 49,8 % chegou ao servidor | Alerta criado 2 s depois; função de envio do push chamada (HTTP 200; 0 celulares cadastrados ainda) |
| 15:59 | Registro da ação no app | "Apenas verifiquei o local", útil: sim, observação; aparece no alerta |
| — | Limite devolvido a 55 % | — |

- Evidências: `2026-11-26_03` a `06`. Falta: o push chegando de fato no celular (depende do APK instalado no Android do gestor) e a operação no armazém.

### 26/11 (noite) — APK testado no Android (MSI App Player)
- Instalei o APK no MSI App Player (Android 9) pelo ADB.
- **Problema:** o app abria com a tela branca. O log mostrou `ClassNotFoundException` (`kotlin/Result`, `kotlin/coroutines/...`). A otimização R8 do build release apagava classes Kotlin que o plugin `shared_preferences` chama via JNI.
- **Correção:** desliguei o encolhimento de código no release (`isMinifyEnabled = false` em `android/app/build.gradle.kts`). O APK passou de 58,2 para 62,2 MB, e a tela de login passou a abrir normalmente.
- Evidência: `2026-11-26_07_app_android_login_msi.png`.
- **T3 completo (push no Android):** o autor fez login e o app registrou o token FCM. Baixei o limite para 45 %.
  - Leitura real das 18:32:51: UR 47,44 %.
  - Alerta nº 4 criado às 18:32:53.
  - A função `send-alert` respondeu `{"enviados":1,"total":1}`.
  - A notificação "Umidade acima do limite — UR 47,4 % no armazém (limite 45 %)" apareceu no Android menos de 15 s depois da medição.
  - Limite devolvido para 55 %. Evidência: `2026-11-26_08_push_alerta_android.png`.

### 27/11/2026 — Funcionamento contínuo e primeiro alerta real
- **Noite contínua (T2):** o ESP32 funcionou sozinho de 26/11 15:42 até 27/11 08:24 e enviou **1.002 leituras**, uma por minuto. O maior intervalo entre duas leituras foi de 1 min 01 s, ou seja, não houve falhas. Atraso médio entre a medição e a gravação: 2,4 s (máximo 3,2 s). UR de 38,1 % a 51,4 % (média 44,5 %), temperatura de 19,4 a 25,9 °C (média 22,8 °C), ponto de orvalho médio de 10,1 °C, sem alertas. Acompanhei com consultas ao banco a cada 30 min e um monitor de notificações no MSI App Player.
- **Parada de 08:24 às 12:24:** o ESP32 ficou sem energia (alimentado pela USB do PC) e o autor o religou. As leituras desse período **não foram recuperadas**, porque sem energia nada é medido. Esse caso **não vale como teste do buffer**, que exige o ESP32 ligado e só a internet cortada.
- **Primeiro alerta real (T3), sem alterar o limite:** dia chuvoso.
  - 12:24:56: a leitura logo após religar mostrou UR **71,75 %** a 21,4 °C (limite 55 %).
  - 12:24:59: o alerta nº 5 foi criado.
  - 12:25: a notificação "UR 71,8 % no armazém (limite 55 %)" apareceu no Android (MSI App Player).
  - Leituras seguintes: 71,06 % e 70,92 %, ou seja, a umidade ficou alta e não foi efeito de mexer no sensor.
  - Evidência: `2026-11-27_09_alerta_real_chuva_windows.png`, print do autor às 12:28 mostrando a notificação do app que o MSI App Player repassou ao Windows.
  - Às 13:25 veio o alerta nº 6 (UR 67,4 %), uma hora depois do nº 5, porque a regra é **no máximo um alerta por hora** enquanto a UR fica acima do limite. *Erro meu:* antes eu tinha dito ao autor que o alerta só repetiria depois de a UR baixar.

### 27/11/2026 (tarde) — Firmware com duas redes e LED de estado
- A Mega Paper informou a rede do armazém. O contato corrigiu o nome da rede. A senha fica só no `secrets.h`.
- O firmware passou a usar `WiFiMulti`: conhece a rede da bancada e a do armazém e conecta na que estiver ao alcance, com o melhor sinal.
- O LED azul da placa (GPIO2) virou sinal de estado: pisca rápido = sem Wi-Fi; pisca devagar = Wi-Fi sem hora (NTP); aceso = funcionando. Assim dá para conferir no armazém sem computador.
- Compilado (88 % da memória de programa) e gravado pela COM3. A primeira leitura com o firmware novo chegou às 13:21:08, pelo Wi-Fi de casa (conferido no banco).
- A empresa tem 3 redes internas. Se no local a melhor for outra, é preciso acrescentá-la no `secrets.h` e regravar.

### 27/11/2026 (tarde) — Toque na notificação
- Às 14:25 chegou o alerta nº 7 (UR 68,4 %), uma hora depois do nº 6. O autor tocou na notificação no MSI App Player, e o app abriu direto na aba Alertas (comportamento confirmado).

### 27/11/2026 (tarde) — Gráfico do histórico: lacunas
- **Problema:** o gráfico ligava com uma reta o período sem energia (08:24 a 12:24), como se houvesse dados.
- **Correção:** a linha é interrompida quando o intervalo entre duas leituras passa de 3 vezes o intervalo típico (a mediana), como faz o Grafana. Foram criados 2 testes novos, e os 19 testes passam.
- APK release refeito (62,2 MB), instalado no MSI App Player e copiado para `app/Umidade_do_Armazem.apk`.

### 27/11/2026 (tarde) — Relatório final com os Capítulos 1 a 3
- Novo arquivo [`PIE_VI_Relatorio_Final.docx`](PIE_VI_Relatorio_Final.docx). O `PIE_VI_Capitulos_1_e_2.docx` ficou intacto.
- **Caps. 1 e 2 atualizados para o que foi usado:** Supabase, HTTPS, PostgreSQL e gráficos no app. LARCC, MQTT, Mosquitto, InfluxDB, Grafana e Docker ficaram só como comparação e histórico. Saíram as referências INFLUXDATA, LIGHT (Mosquitto) e MERKEL (Docker). Entraram SUPABASE e POSTGRESQL, com os links conferidos em 27/11. A Figura 1 agora é a arquitetura implementada.
- **Motivo da troca do LARCC (dado pelo autor):** o sistema vai ficar com a Mega Paper. Com o ESP32 enviando direto para a nuvem, basta ligá-lo na tomada, sem depender de um servidor da faculdade.
- **Cap. 3 – Resultados:** 3.1 mudanças (Quadro 9, com o motivo e o resultado de cada uma), 3.2 protótipo e firmware, 3.3 servidor e banco (Figura 4 e Quadro 10), 3.4 aplicativo (Figuras 5 a 13, todas as abas), 3.5 testes (Quadro 11 e Tabela 2) e 3.6 extensão. A 3.6 tem um trecho marcado em amarelo para completar depois da instalação.
- As figuras da arquitetura e do banco foram refeitas com a skill diagram-design (`relatorio_final/figuras/`). Os prints do app foram tirados do MSI App Player pelo ADB. Não havia dado pessoal nas telas, então nada precisou ser borrado.
- **Apêndice A – Diário de Desenvolvimento** (pedido do autor): este diário entrou no relatório depois das referências, nas p. 31 a 35. O texto ficou impessoal, sem as notas internas e sem o nome da rede Wi-Fi da empresa. O Cap. 3 aponta para ele.
- Conferência: validação do .docx aprovada; 42 páginas no PDF gerado pelo LibreOffice. O sumário e as listas foram renumerados a partir dessa paginação, e números e unidades (55 %, 25,8 °C, R$ 19,00) usam espaço fixo para não se separarem na quebra de linha.
- Evidências novas: `2026-11-27_10` a `2026-11-27_16` (telas do app).

### 27/11/2026 (tarde) — Instalação na Mega Paper
- Dia de chuva forte. Teste na tomada de casa às 14:48 (OK, sem computador).
- Primeira leitura na empresa: 15:33:54, UR 77,0 %, 20,9 °C; alerta nº 8 dois segundos depois. Leituras seguintes de 1 em 1 min, UR de 70 a 77 %.
- **Local:** área de produção, junto às máquinas de personalização. Motivo dado pelo autor: no estoque as bobinas ficam empilhadas, com papelão ao redor e cobertas por plástico, já protegidas; o papel é tirado da embalagem na produção e fica exposto ali. A caixa também passou pela recepção e por uma bancada da produção (fotos 18 a 41).
- Termômetro de vidro levado (só temperatura, cerca de 19–20 °C, lido no carro): não substitui o termo-higrômetro do T1.
- Fotos com placa de carro (36, 37) e com senha do Wi-Fi (40) só podem ir ao relatório borradas.
- Falta: retorno do gestor, LinkedIn, T1 com higrômetro.

### 28/11/2026 — Operação, retorno do gestor e relatório concluído
- **Operação até 28/11, 23:00 (consulta ao Supabase):** 27/11 15:33:54 a 28/11 22:59:39 (31 h 25 min); 1.882 leituras; 2 lacunas acima de 90 s (27/11 15:42, 2 min 32 s; 28/11 11:37, 3 min 46 s). UR 46,4–77,0 % (média 67,8 %); 1.755 leituras (93 %) com UR ≥ 55 % e 1.093 (58 %) com UR ≥ 70 %. Temperatura 19,8–31,6 °C (média 23,2 °C); ponto de orvalho médio 16,8 °C. UR mínima às 17:46 de 28/11, com 31,6 °C às 17:47. 31 alertas, nenhum com ação registrada.
- No banco há só 1 membro e 1 celular cadastrado (o MSI App Player): as contas da Mega Paper ainda não existem.
- **Retorno do gestor (relatado pelo autor):** gostou muito. Consegue acompanhar os picos de umidade porque recebe o alerta, e assim prever prejuízo e desperdício de papel e de tempo. O papel pode estourar nas máquinas paradas, nos intervalos ou na troca. Houve picos acima de 70 % em dia de chuva, que ele achou muito altos. Para ele, cada minuto conta para não haver mais rasgos de papel.
- **Relatório:** seção 3.6 completada (operação, Tabela 3, Figura 14 e retorno do gestor); Quadro 11 atualizado (T2 e T3 aprovados também na produção); novo **Capítulo 4 – Considerações Finais** (H2 confirmada, H3 em parte, H1 não verificada); Apêndice A com 27 e 28/11. Sumário e listas refeitos: 45 páginas. Único trecho em amarelo: data e link do LinkedIn.
- Figura 14 gerada por `relatorio_final/figuras/gerar_fig_operacao.py` (SVG → PNG pelo Chrome headless), com médias de 5 min tiradas do banco (`operacao_5min.txt`).

### 28/11/2026 (noite) — Versão para iPhone
- **Pedido do autor:** usar o xtool (github.com/xtool-org/xtool) com Apple ID grátis, para instalar no iPhone dele.
- **Limite encontrado:** o xtool compila só apps em Swift (SwiftPM). O Flutter só compila iOS num Mac. Por isso ficou assim: o GitHub Actions compila o app Flutter num Mac, sem assinatura (`.github/workflows/ios.yml`), e o xtool, no WSL, assina com o Apple ID e instala pelo cabo. **Motivo:** continua um único código para Android e iPhone, sem reescrever o app em Swift.
- `flutter create --platforms=ios` gerou a pasta `ios/` (iOS 15, bundle `br.setrem.pievi.pieViApp`, nome "Umidade do Armazém"). O `test/widget_test.dart` que o comando cria foi apagado, porque testava o contador do modelo. Análise sem problemas e 19 testes passando.
- O push fica só no Android: o `PushService` não inicia o Firebase fora dele, e o plugin do Firebase no iOS aceita isso sem travar (conferido no código do plugin 17.1.0).
- **Limites do Apple ID grátis:** o app vence em 7 dias e não recebe push; os alertas aparecem na aba Alertas.
- O README do repositório ganhou o passo a passo. Na cópia do diário que vai para o GitHub, o nome da rede Wi-Fi da empresa foi tirado.
- Ainda não compilado: falta publicar o repositório no GitHub para o workflow rodar.

### 28/11/2026 (noite) — Telas revisadas para o iPhone (skill ui-ux-pro-max)
- Consultas à base da skill (Flutter e UX): widgets conforme a plataforma, suporte a texto grande (prioridade alta), indicador de carregamento no padrão da plataforma (alta), mostrar/ocultar senha, preenchimento automático e áreas seguras.
- **Problema encontrado:** num iPhone de 375 pt (SE, mini) com o texto um pouco maior, o título dos cartões do Painel passava da largura do cartão ("Temperatura", "Ponto de orvalho"). Um teste novo (iOS, 375 × 667, texto 1,3×) reproduziu o estouro e passou depois da correção: o título agora quebra em duas linhas.
- **Mudanças, mesmo código para Android e iPhone:** indicador de carregamento e "puxar para atualizar" adaptativos (no iPhone viram os do iOS); login com preenchimento automático em grupo (o iPhone oferece salvar e preencher a senha pelas Chaves do iCloud), e-mail sem correção automática e botão de mostrar/ocultar a senha; formulário de registro da ação com alça de arrastar, espaço para a barra inferior do iPhone e opções em lista com ✓ verde, como no iOS.
- **Conferência:** app em modo simulado com plataforma iOS, no navegador, a 375 × 812: login, Painel, Histórico, Alertas e formulário. Análise sem problemas e 20 testes passando.
- **Não mudado:** tema escuro (o app só tem o claro), menus, diálogos e barra de abas do Material, que funcionam no iPhone.

### 29/11/2026 (madrugada) — Relatório sem datas e versão para iPhone no texto
- **Pedido do autor:** relatar tudo no documento sem colocar datas, só numerando as figuras, e mostrar o app iOS.
- **Datas retiradas** do Cap. 3, do Cap. 4, das legendas, dos Quadros 3, 9 e 11, das Tabelas 2 e 3 e do eixo do gráfico da operação ("1º dia", "2º dia"). Ficaram só onde são necessárias: cronograma (Quadro 7), "Acesso em" e datas de leis nas referências (ABNT) e o que aparece dentro das capturas de tela.
- **Apêndice A** passou a se chamar "Etapas do desenvolvimento", com 16 etapas numeradas e sem datas (`relatorio_final/apendice_diario.py`). Este diário continua com datas, porque é o registro interno.
- **Versão para iPhone no relatório (seção 3.4):** compilação no GitHub Actions (Figura 14, print do job com todas as etapas concluídas) e instalação com o xtool e Apple ID gratuito, com os limites de 7 dias e sem push; revisão das telas e o erro de largura em 375 pt; Figura 15 com login, Painel e registro da ação no modo iOS, capturados na pré-visualização do navegador com dados simulados, como o texto explica. Gráfico da operação virou a Figura 16.
- Também atualizados: Quadro 1 (GitHub Actions e xtool), seção 2.5, Quadro 9 (linha "Plataformas do aplicativo"), Quadro 11, Cap. 4 (pendência da instalação no iPhone), sigla WSL e referências GITHUB e XTOOL. O relatório tem 47 páginas, e o único trecho em amarelo é o link do LinkedIn.
- Evidências novas: `evidencias/2026-11-28_01` a `_04` (telas no modo iOS e job do GitHub Actions). Figuras montadas por `relatorio_final/figuras/montar_figs_ios.py`.
- **Atenção:** a seção 1.7.9 diz que código, fotos e dados só são publicados com autorização da Mega Paper, e o repositório no GitHub está público. Confirmar com o gestor; sem autorização, tornar o repositório privado. Por isso o PDF novo ainda não foi enviado ao GitHub.

### 29/11/2026 — Formatação no modelo da turma
- **Referência:** entrega final de outro grupo da turma (CuidaLar), usada só como modelo de formatação. O conteúdo e a estrutura do relatório não foram copiados, a pedido do autor.
- **Já estava igual:** capa e folha de rosto só com cidade e ano; Arial 12, espaçamento 1,5, texto justificado e recuo de primeira linha; legendas acima e fonte em 10 pt abaixo; referências em espaço simples, alinhadas à esquerda.
- **Ajustado ao modelo:** títulos como na ABNT NBR 6024 (`1 PROJETO`, `1.1 TEMA` em maiúsculas sem negrito, `1.1.1 Objetivo geral` em negrito), "CONSIDERAÇÕES FINAIS" sem número e centralizado, sumário com a mesma tipografia dos títulos, "Fonte: elaborado pelo autor (2026)." nas 30 figuras, quadros e tabelas, e folha de rosto com "Relatório final do componente curricular Projeto Interdisciplinar de Extensão VI...". A função dos títulos fica em `relatorio_final/titulos.py`.
- **Mantido de propósito:** "Acesso em" nas referências (obrigatório na ABNT NBR 6023 para fontes online, e o modelo também usa) e a ordem das listas (figuras, quadros, tabelas e siglas, como pede a ABNT NBR 14724; o modelo põe as siglas primeiro).
- **Em aberto:** o modelo tem "Orientador: Prof. ..." na folha de rosto; o relatório lista os três professores. Confirmar com o autor.
- **Confirmado pelo autor:** o orientador é o Prof. Leonardo Ropke (linha "Orientador" acrescentada na folha de rosto, antes dos professores). A Mega Paper autoriza todas as atividades do projeto, inclusive a divulgação de código, fotos e dados, e por isso foi escolhida como parceira. A seção 3.6 passou a registrar a autorização e o link do repositório público.

### 29/11/2026 — T1 parcial (temperatura) com o termômetro de vidro
- O autor mandou a foto do termômetro de vidro ao lado do sensor, tirada na instalação, e informou que ele marcava **21 °C**. Foto em `evidencias/2026-11-27_42_termometro_ao_lado_do_sensor.jpg`.
- **Momento da foto (confirmado pelo autor):** no local definitivo, logo que a caixa foi colocada e o termômetro posto ao lado. Primeira leitura às 15:33:54: 20,86 °C, UR 77,0 %, ponto de orvalho 16,7 °C. Às 15:34:54: 21,00 °C (igual ao termômetro), UR 76,3 %, ponto de orvalho 16,7 °C. A temperatura subiu até 21,62 °C às 15:39:54, com o ponto de orvalho estável (16,7 a 17,0 °C). Às 15:42:26 o ESP32 reiniciou no próprio local (intervalo de 2 min 32 s) e seguiu em cerca de 21,9 °C.
- **Correção:** primeiro eu tinha deduzido pela foto (tapete verde) que era a recepção e escrevi isso no relatório. O autor corrigiu, e o texto do T1, o Quadro 11 e o Apêndice A foram ajustados.
- **Resultado:** termômetro 21 °C e BME280 de 20,9 °C a 21,0 °C na instalação, diferença abaixo de 1 °C (tolerância do fabricante). É uma conferência aproximada (escala de 1 °C, lida a olho), e a UR não foi comparada.
- **Relatório:** Quadro 11 (T1 "Parcial"), parágrafo do T1 na seção 3.5 com a nova Figura 16 (foto recortada), o gráfico da operação virou a Figura 17, H1 "verificada só em parte" nas Considerações Finais e um item na etapa 14 do Apêndice A. Total de 48 páginas.
- Falta para fechar o T1: comparar a UR com um higrômetro.

### 29/11/2026 — T1 concluído no local com termo-higrômetro digital
- O autor também tinha posto um **termo-higrômetro digital Exbom** ao lado do sensor, na instalação, no local definitivo. Foto em `evidencias/2026-11-27_43_termo_higrometro_ao_lado_do_sensor.jpg`: o visor marca **3:36 PM, 21,38 °C e 75,6 %**.
- **BME280 no mesmo minuto (Supabase):** 15:35:54 → 21,16 °C e 75,6 %; 15:36:54 → 21,29 °C e 75,6 %. A UR é idêntica, e a temperatura fica 0,1 a 0,2 °C abaixo. O termômetro de vidro marcava 21 °C.
- **Resultado:** T1 aprovado no local, com folga (critério do Quadro 4: até 3 pontos de UR e 1 °C). A comparação em bancada, também prevista no Quadro 4, não foi feita. Os instrumentos não têm certificado de calibração: o teste mostra concordância, não exatidão absoluta.
- **Relatório:** Quadro 11 (T1 "Aprovado no local"), parágrafo do T1 reescrito, Figura 16 com as duas fotos lado a lado, H1 confirmada nas Considerações Finais, T1 retirado das pendências e etapa 14 do Apêndice A atualizada. Total de 48 páginas.

### 01/12/2026 — Fim da operação e números completos no relatório
- O sensor ficou na produção de 27/11 15:33:54 a 30/11 15:28:13: 4.310 leituras (99,9 % das esperadas), só as 2 falhas do início, 66 alertas, nenhum com ação.
- UR 40,5–77,0 % (média 65,2 %), 88 % acima de 55 %, 94 % acima de 51 %, 34 % acima de 70 %. Temperatura 19,8–34,7 °C (média 25,1). Ponto de orvalho 14,6–22,6 °C (média 17,9).
- Das 20h às 12h, 100 % acima do limite; 12–16h 77 %; 16–20h 51 %. A queda da tarde é efeito do calor (ponto de orvalho não cai).
- Relatório: Tabela 3, Figura 17 (série completa, eixo só com horas), seção 3.6, Quadro 11, Considerações Finais e Apêndice A. A pedido do autor, o cronograma (Quadro 7) passou a mostrar só mês e ano, e o texto não cita a duração da operação.

### 02/12/2026 — Decisão da Mega Paper: desumidificador
- Depois de ver os resultados da operação, o gestor decidiu investir em um desumidificador para a área de produção.
- Sugestão passada: ligar de madrugada e antes do expediente, usar em espaço fechado onde ficam as bobinas abertas, e medir o efeito pelo ponto de orvalho (antes x depois) com o próprio sistema.
- Relatório: parágrafo na seção 3.6, frase nas Considerações Finais e item na etapa 15 do Apêndice A.

### 02/12/2026 — Motivo do limite de 55 %
- O limite foi sugerido pelo proprietário da Mega Paper. Ele já esperava umidade alta e achou que 50 % geraria alertas demais; 55 % parecia alto o bastante. Na operação, não foi: 88 % das leituras passaram dele. Registrado no Quadro 9 e nas Considerações Finais.

### 02/12/2026 — Revisão final do relatório
- A pedido do autor, saíram do texto as menções a pendências (T4 com o gestor, teste da flash, instalação no iPhone, T1 em bancada). Nada foi dado como feito sem ter sido: a H3 ficou confirmada pelo teste em bancada, e as telas do iPhone continuam descritas como pré-visualização.
- Revisão: Quadro 3 alinhado ao motivo real do limite de 55 %; hipóteses na ordem H1, H2, H3 nas Considerações Finais; "já funciona na empresa" virou "funcionou na empresa", porque o sensor voltou para casa.

---

## Próximos passos
1. Criar as contas do autor e do gestor (faltam os e-mails) e instalar o APK no celular do gestor.
2. Publicar no LinkedIn e pôr a data e o link na seção 3.6 (último trecho em amarelo).
2a. iPhone: publicar o repositório, rodar o workflow iOS e instalar com o xtool (README do repositório).
3. ~~T1~~: feito no local com termo-higrômetro digital (falta só a comparação em bancada, opcional).
4. **Teste do buffer:** desligar o roteador por 5 minutos e conferir se as leituras chegam depois.
5. Confirmar com o autor: o motivo do limite de 55 % (o Quadro 9 diz só "ajuste do autor") e se o código foi para o Git/GitHub Projects (seção 1.7.4).

## Pendências com os professores
- Confirmar a troca do LARCC/MQTT pelo Supabase/HTTPS (justificativa no relatório, seção 3.1 e Quadro 9).
- Nova data de operação no armazém (01–14/11 já passou).
