# Arquitetura e Estrutura Completa do Ecossistema (Conect / RustDesk Suite)

Este documento descreve a arquitetura integral, papéis, protocolos de rede, esteiras de compilação e lógica de execução dos quatro componentes que formam a solução completa de suporte e controle remoto.

Projetado para leitura universal por desenvolvedores e **Agentes de Inteligência Artificial** (Claude Code, Cursor, Windsurf, Copilot, ChatGPT, Gemini, etc.).

---

## 1. Visão Geral dos 4 Componentes do Ecossistema

O ambiente é composto por quatro projetos interdependentes localizados em `C:\Projetos`:

```
C:\Projetos\
├── conect/                  # 1. CLIENTE: App Desktop / Portable (Rust + Flutter)
├── rustdesk-server-master/  # 2. CORE SERVER: Servidores de ID/Sinalização (HBBS) e Relay (HBBR) (Rust)
├── rustdesk-api-master/     # 3. MANAGEMENT API: API Web de Usuários, Agenda e Dispositivos (Go / Gin)
└── rustdesk-api-web/        # 4. ADMIN WEB PANEL: Painel Web de Administração (Vue 3 + Vite)
```

### Matriz de Tecnologias e Portas

| Componente | Diretório | Linguagem / Framework | Portas Padrão | Função Principal |
| :--- | :--- | :--- | :--- | :--- |
| **Cliente** | `conect/` | Rust (Core) + Flutter (UI) | N/A (Cliente) | App do operador e do cliente final (`Suporte-Cliente.exe`) |
| **Server Core** | `rustdesk-server-master/` | Rust (Tokio, Axum, Sqlx) | `21115`, `21116`, `21117`, `21118`, `21119` | HBBS (ID/STUN/Hole punching) e HBBR (Túnel Relay) |
| **API Server** | `rustdesk-api-master/` | Go 1.23 (Gin, GORM, JWT) | `21114` | Autenticação, catálogo de endereços, auditoria e configs |
| **Web Admin** | `rustdesk-api-web/` | Vue 3, Vite, Element Plus | `5173` (Dev) / Servido na API | Interface web para gestão de computadores, usuários e tags |

---

## 2. Diagrama de Comunicação e Topologia

```mermaid
flowchart TD
    subgraph Clientes ["Clientes Finais (conect)"]
        Operador["Cliente Operador (conect)"]
        Remoto["Cliente Host Remoto (conect)"]
    end

    subgraph InfraRede ["RustDesk Server Core (rustdesk-server-master)"]
        HBBS["HBBS (Portas 21115 / 21116 UDP/TCP)<br/>- Registro de IDs e Chaves<br/>- NAT Traversal / STUN<br/>- Orquestrador P2P"]
        HBBR["HBBR (Porta 21117 TCP)<br/>- Relay Cego Criptografado<br/>- Fallback de Rede"]
    end

    subgraph Gestao ["Gestão & Administração"]
        API["RustDesk API (rustdesk-api-master)<br/>Porta 21114 (Go / Gin)<br/>- Auth JWT / Usuários<br/>- Address Book / Tags<br/>- Logs de Sessão / Auditoria"]
        WebAdmin["Painel Web (rustdesk-api-web)<br/>Vue 3 + Element Plus<br/>- Dashboard de Dispositivos<br/>- Gestão de Acessos"]
        DB[(Banco SQLite / GORM)]
    end

    Operador -->|"1. Registro & STUN"| HBBS
    Remoto -->|"1. Registro & STUN"| HBBS
    Operador <-->|"2a. Conexão P2P Direta (Hole Punching UDP)"| Remoto
    Operador <-->|"2b. Conexão Relay (Fallback TCP)"| HBBR
    Remoto <-->|"2b. Conexão Relay (Fallback TCP)"| HBBR

    Operador -->|"Login & Sincronização de Agenda (/api)"| API
    Remoto -->|"Reporta Status Online/Offline (/api)"| API
    WebAdmin -->|"Consome Endpoints REST"| API
    API -->|"Lê e Escreve"| DB
```

---

## 3. Detalhamento dos Componentes

### 3.1 `conect/` — O Cliente de Controle Remoto
- **Propósito**: É o software executável executado na máquina do técnico e na máquina do cliente assistido.
- **Estrutura Chave**:
  - `src/`: Core em Rust que implementa o loop de eventos, decodificação de vídeo e áudio, captura de teclado/mouse e criptografia E2E.
  - `src/rendezvous_mediator.rs`: Mantém contato com o HBBS e com a API HTTP.
  - `libs/scrap/`: Captura de tela rápida via API DXGI Desktop Duplication (Windows) e codecs H.264/H.265/VP9.
  - `flutter/`: Interface gráfica moderna em Flutter integrada via Rust FFI (`flutter_rust_bridge`).
- **Forma de Execução e Build**:
  - `build_flutter_dll.bat`: Compila `librustdesk.dll` com Cargo.
  - `build_custom_client.bat`: Compila o Flutter em Release, anexa a DLL e empacota tudo via script Python (`libs/portable/generate.py`), produzindo o executável final `Suporte-Cliente.exe`.

---

### 3.2 `rustdesk-server-master/` — O Núcleo de Infraestrutura de Rede
- **Propósito**: Sinalização, negociação NAT e roteamento de fluxo.
- **Binários Gerados**:
  - **`hbbs`** (RustDesk ID / Rendezvous Server):
    - Escuta UDP e TCP nas portas `21115` e `21116`.
    - Guarda em memória e banco local (`db_v2.sqlite3`) o mapeamento de ID da máquina para seu endereço IP:Porta público.
    - Quando o Cliente pede conexão, o HBBS comanda ambos os lados a dispararem pacotes UDP simultâneos (Hole Punching).
  - **`hbbr`** (RustDesk Relay Server):
    - Escuta na porta `21117` (TCP).
    - Se a negociação P2P falhar, as duas pontas conectam no HBBR com um token de sessão efêmero. O HBBR realiza o roteamento cego dos pacotes criptografados.
- **Forma de Execução**:
  - Script [iniciar_servidor_rustdesk.bat](file:///c:/Projetos/conect/iniciar_servidor_rustdesk.bat), que executa `hbbs.exe` e `hbbr.exe` a partir de `C:\Projetos\rustdesk-server-master\target\release`.

---

### 3.3 `rustdesk-api-master/` — A API de Gestão e Autenticação
- **Propósito**: Backend de serviços de valor agregado (substituto do RustDesk Pro Server).
- **Tecnologia**: Escrito em **Go 1.23**, utilizando o framework **Gin**, ORM **GORM**, suporte a SQLite/MySQL/PostgreSQL, autenticação JWT, LDAP e OIDC.
- **Configuração (`conf/config.yaml`)**:
  - `gin.api-addr`: `0.0.0.0:21114`
  - `rustdesk.id-server`: IP do HBBS na porta `21116`
  - `rustdesk.relay-server`: IP do HBBR na porta `21117`
  - `rustdesk.key`: Chave pública de assinatura dos servidores
- **Principais Funcionalidades**:
  - `/api/login`: Autenticação dos operadores.
  - `/api/ab` (Address Book): Catálogo centralizado de computadores clientes com apelidos, notas e status online/offline.
  - Sincronização e envio de configurações automáticas para clientes.
  - Registro de auditoria e tempo de conexão das sessões de suporte.
- **Execução / Build**:
  - `build.bat` ou rodando o binário pré-compilado `rustdesk-api.exe` / `apimain.exe`.

---

### 3.4 `rustdesk-api-web/` — O Painel Administrativo Web
- **Propósito**: Interface visual web para administradores gerenciarem a base de suporte sem depender do aplicativo cliente.
- **Tecnologia**:
  - **Vue 3** (Composition API) + **Vite**.
  - Componentes de interface: **Element Plus**.
  - Gerenciamento de estado: **Pinia**.
- **Funcionalidades no Painel**:
  - Visualização gráfica de todos os terminais conectados.
  - Criação de usuários e perfis de permissão (administradores vs atendentes).
  - Atribuição de tags/grupos para organizar clientes (ex: Setor Fiscal, Filial 1, Suporte VIP).
  - Acesso a logs de auditoria detalhados.
- **Forma de Execução e Build**:
  - Modo Desenvolvimento: `npm run dev` (porta local `5173`).
  - Build de Produção: `npm run build` (gera pasta `dist/`, cujos arquivos estáticos podem ser servidos diretamente pela API em Go).

---

## 4. Fluxo Completo de uma Conexão de Suporte

1. **Subida da Infraestrutura**:
   - `hbbs` e `hbbr` rodam nas portas 21116 e 21117.
   - `rustdesk-api` roda na porta 21114.
2. **Inicialização do Cliente do Usuário (`Suporte-Cliente.exe`)**:
   - Conecta ao `hbbs` informando seu ID único e chave pública gerada localmente.
   - Registra seu heartbeat na API (porta 21114), ficando com status "Online" no painel web.
3. **Atendimento pelo Técnico**:
   - O técnico abre o aplicativo `conect` ou o painel web `rustdesk-api-web`.
   - Localiza a máquina na lista de dispositivos (Address Book) sincronizada da API.
   - Solicita a conexão remota para o ID de destino.
4. **Estabelecimento de Túnel**:
   - O HBBS tenta parear o IP e porta UDP de ambos diretamente (P2P).
   - Se houver bloqueio de NAT/Firewall, HBBS redireciona ambos para o HBBR (Relay).
5. **Sessão Segura**:
   - Troca de chaves assimétricas X25519 e cifra de fluxo ChaCha20-Poly1305.
   - Streaming em tempo real de tela via DXGI e controle de mouse/teclado via Enigo.
   - Ao encerrar, o encerramento é reportado à API para fins de log e métricas.
