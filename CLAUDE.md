@AGENTS.md

# Conect / Suporte Eros

Fork do RustDesk (Rust + Flutter) com a marca **Suporte Eros**, da Eros Sistemas. Gera o cliente Windows `Suporte-Cliente.exe` e o APK Android `SuporteEros-<versão>-arm64.apk`. As regras gerais de código estão no `AGENTS.md`, importado acima; aqui fica só o que é próprio deste fork.

Para servidores, portas e fluxo de conexão, leia `ARCHITECTURE.md`. Ele descreve também `rustdesk-server-master`, `rustdesk-api-master` (Go) e `rustdesk-api-web` (Vue), que são projetos separados e podem não existir nesta máquina.

## Regras do projeto

- **Nunca alterar os arquivos `.bat`.** Se algo não funcionar, adapte o ambiente ao que eles esperam ou rode os comandos equivalentes fora deles.
- Responder e escrever textos de tela em português do Brasil. Comentários no código seguem em inglês, como o restante do fonte.
- Trabalhar na branch `master`. A `main` e a `desenvolvimento` do remoto estão desatualizadas e não têm as personalizações do Suporte Eros.
- `libs/hbb_common` está versionado dentro deste repositório com alterações próprias, apesar do `.gitmodules`. Edite direto e não o substitua pela versão oficial.
- Não editar arquivos gerados: `src/version.rs`, `src/bridge_generated*.rs`, `flutter/lib/generated_bridge*.dart`, `libs/portable/app_metadata.toml` e `libs/portable/data.bin`.
- Nunca versionar `flutter/android/key.properties` nem a chave de assinatura.

## Onde está a personalização

| O quê | Onde |
| --- | --- |
| Nome do app (`SuporteEros`), servidor e chave pública | `libs/hbb_common/src/config.rs`: `APP_NAME`, `RENDEZVOUS_SERVERS`, `get_pub_key` |
| URL da API (`EROS_API_SERVER`) e consulta de nova versão | `src/common.rs`: `get_api_server`, `do_check_software_update` |
| Download e instalação da atualização | `src/updater.rs`, `src/platform/windows.rs`, `libs/portable/src/main.rs` |
| Grupos de acesso compartilhados (criar, renomear, excluir) | `flutter/lib/models/ab_model.dart`, `flutter/lib/common/widgets/address_book.dart` |
| Tela inicial do desktop | `flutter/lib/desktop/pages/desktop_home_page.dart` |
| Identidade Android (`br.com.erossistemas.suporte`) | `flutter/android/app/build.gradle`, `AndroidManifest.xml`, Kotlin em `com/carriez/flutter_hbb/` |
| Textos em português | `src/lang/ptbr.rs` |
| Instruções de instalação para clientes | `tutorial-android/` |

## Cuidados

- `get_api_server` ignora os parâmetros e sempre devolve `EROS_API_SERVER`: configurar outra API no cliente não tem efeito.
- Clientes até a 1.5.3 ainda usam `http://rs-ny.erossistemas.com.br:21114`. Não presuma que todos já estão em HTTPS.
- Mudar `APP_NAME`, a chave pública, o servidor ou o `applicationId` afeta clientes já instalados (configuração, conexão ou atualização). Confirme com o usuário antes.
- `--update` extrai o app em uma pasta própria, e a instalação copia essa pasta inteira. Não faça a atualização rodar direto do `%TEMP%`.
- Em textos novos, chame "address book" de **grupo de acesso**. Os textos antigos ainda usam outros nomes ("Lista de Endereços", por exemplo); não os altere sem pedido.
- Texto novo de tela: use `translate('chave')` e inclua a chave em `ptbr.rs`; inclua em `en.rs` só se o texto em inglês for diferente da chave. Este fork não replica chaves próprias em `template.rs` nem nos outros idiomas.

## Versão

A versão precisa ser a mesma em `Cargo.toml` (`version`) e `flutter/pubspec.yaml` (`version: X.Y.Z+N`). O `Cargo.lock` também precisa acompanhar, porque o build Android usa `--locked`. No Android, o `N` tem de aumentar a cada APK publicado.

Depois de gerar o cliente Windows, a versão cadastrada no painel (Versões do Cliente) deve ser exatamente a mostrada no fim do build.

## Build

Os scripts usam o caminho fixo `C:\Projetos\conect`.

| Objetivo | Comando |
| --- | --- |
| Cliente Windows final (recompila a DLL se a versão mudou) | `build_custom_client.bat` |
| Só a `librustdesk.dll` | `build_flutter_dll.bat` |
| APK completo (Rust no WSL + Flutter) | `build_android.bat` |
| Só o APK, com a `.so` já compilada | `build_android_apk.bat` |

- **Alterou Rust?** Rode `build_flutter_dll.bat` antes de `build_custom_client.bat`. Este último só compara `src/version.rs` com o `Cargo.toml`, e um `cargo check` já atualiza o `version.rs`: ele pode empacotar a DLL antiga mostrando a versão nova.
- No Android vale o mesmo: se o Rust mudou, use `build_android.bat`, não só `build_android_apk.bat`.
- Windows: Visual Studio com C++ x64, LLVM em `C:\Program Files\LLVM`, vcpkg em `C:\vcpkg`, Flutter 3.24.5 e Python 3 (`py -3`).
- Android: WSL Ubuntu (requisitos no topo de `build_android_lib.sh`), JDK 17 no caminho fixado em `build_android_apk.bat` e `key.properties`. O código precisa compilar com Rust 1.75, usado nesse build.
- Clone novo, ou mudou a assinatura de uma função em `src/flutter_ffi.rs`? Os arquivos da ponte não são versionados: gere-os com `flutter_rust_bridge_codegen` 1.80.1; o comando está em `.github/workflows/bridge.yml`.

## Verificação

- Rust: `cargo check --features flutter`, com `VCPKG_ROOT` e `LIBCLANG_PATH` definidos como em `build_flutter_dll.bat`.
- Flutter: `flutter analyze` dentro de `flutter/`, comparando apenas os arquivos alterados.
- Os builds são demorados: valide com os comandos acima e gere o executável ou APK só quando for preciso testar ou entregar.
