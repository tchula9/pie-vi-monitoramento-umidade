# PIE VI – Monitoramento de umidade e condensação com IoT

Projeto Interdisciplinar de Extensão VI – Engenharia de Computação, Setrem (2026).
Autor: Wesley Dos Santos Machado. Parceiro: Mega Paper Ltda - ME.

ESP32 + BME280 mede UR e temperatura a cada 60 s e envia por HTTPS ao Supabase (PostgreSQL).
Um gatilho cria o alerta quando a UR passa do limite e o Firebase Cloud Messaging avisa o celular.
O aplicativo Flutter mostra painel, histórico e alertas.

| Pasta | Conteúdo |
|---|---|
| `app/` | Aplicativo Flutter (Android e iPhone) |
| `firmware/` | Programas do ESP32 (`pievi_sensor`, `teste_sensor`) |
| `servidor/` | Esquema do banco (`supabase_esquema.sql`) e função `send-alert` |
| `docs/` | Relatório final, documentação técnica, diário e guia de montagem |

## Como testar o aplicativo (professor)
Os APKs ficam na pasta [`apk/`](apk/) (abrir o arquivo e clicar em "Download raw file"). Funcionam em celulares Android 64 bits (ARM), que são praticamente todos os atuais.

| Arquivo | Dados | Login |
|---|---|---|
| `Umidade_do_Armazem-demo.apk` | Simulados, sem internet | qualquer e-mail e a senha `megapaper` |
| `Umidade_do_Armazem.apk` | Reais, do Supabase (operação na Mega Paper) | conta criada pelo autor; pedir ao Wesley |

Roteiro: painel com UR, temperatura e ponto de orvalho; histórico com filtros, gráficos e exportação PDF/CSV; aba Alertas com registro da ação tomada.

## Configuração
- Firmware: copiar `firmware/pievi_sensor/secrets.example.h` para `secrets.h` e preencher Wi-Fi, servidor e chave do dispositivo.
- App: colocar o `google-services.json` do projeto Firebase em `app/android/app/`.
- Segredos (chave do Firebase, segredo do gatilho) ficam no Vault do Supabase, nunca no repositório.

## iPhone com Apple ID grátis
O Windows não compila iOS. O workflow `.github/workflows/ios.yml` compila o app num Mac do GitHub, sem assinatura, e publica `Umidade_do_Armazem.ipa` como artefato. A assinatura e a instalação são feitas no PC com o [xtool](https://github.com/xtool-org/xtool), pelo WSL:

1. Instalar o Ubuntu no WSL e o [usbipd-win](https://learn.microsoft.com/windows/wsl/connect-usb), que passa o iPhone ao WSL pelo cabo. No Ubuntu: `sudo apt-get install usbmuxd libfuse2t64`.
2. Baixar o xtool da [última versão](https://github.com/xtool-org/xtool/releases/latest) (`xtool-x86_64.AppImage`), renomear para `xtool` e pôr no PATH.
3. Ligar o iPhone, tocar em "Confiar", rodar `usbipd attach --wsl --busid <id>` no Windows e conferir com `xtool devices` no Ubuntu.
4. `xtool auth login`, no modo Password, com um Apple ID comum. O próprio xtool recomenda usar um Apple ID secundário.
5. Baixar o artefato `Umidade_do_Armazem-ios` da última execução do workflow e rodar `xtool install Umidade_do_Armazem.ipa`.
6. No iPhone: ativar o Modo de Desenvolvedor (Ajustes > Privacidade e Segurança) e confiar no Apple ID em Ajustes > Geral > VPN e Gerenciamento de Dispositivos.

Limites do Apple ID grátis: o app vence em 7 dias, e aí é só repetir o passo 5. Também não há notificação push, então os alertas aparecem na aba Alertas, com o app aberto.
