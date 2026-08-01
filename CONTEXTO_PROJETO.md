# App Barbearia — Contexto do Projeto

> Este arquivo serve como contexto para qualquer IA (Kiro, Claude, etc.) que continue o desenvolvimento.
> Última atualização: 2026-07-30

---

## 1. Visão Geral

App de agendamento para uma barbearia real com ~300 clientes e 3+ barbeiros.
Duas visões principais:
- **Barbeiro**: agenda do dia, histórico, valor cobrado vs recebido, forma de pagamento
- **Cliente**: lista de barbeiros, horários livres, escolha de serviços, histórico

---

## 2. Status Atual dos Passos

| Passo | Descrição | Status |
|-------|-----------|--------|
| 1 | Banco de dados + RLS + regras de negócio | ✅ Completo |
| 2 | Backend FastAPI (Python) | ✅ Completo e rodando local |
| 2.1 | Cadastro do barbeiro Paulo no sistema | ✅ Completo (ID: 7c957fb3-6a71-4366-89e3-7af4214ea537) |
| 2.2 | Teste simples do frontend (HTML puro) | ✅ Funcional (com troubleshooting CORS) |
| 3 | Frontend React (visão barbeiro) | 🔧 **80% completo** |
| 3.1 | Setup Vite + React + TypeScript | ✅ Completo |
| 3.2 | API Client + Auth + Hooks | ✅ Completo |
| 3.3 | Componentes UI + Layout | ✅ Completo |
| 3.4 | Tela Login (seleção barbeiro) | ✅ Completo |
| 3.5 | Tela Agenda (cards + concluir atendimento) | ✅ Completo |
| 3.6 | Tela Pagamentos (form + validação) | ✅ Completo |
| 3.7 | Tela Financeira (resumo por período) | ⬜ **Próximo passo** |
| 4 | App do cliente — agendamento simples | ⬜ Pendente |
| 5 | Publicação e testes gratuitos | ⬜ Pendente |

---

## 3. Arquitetura

```
App (browser/celular)
     ↓
FastAPI (Python) — rodando em localhost:8000
     ↓
Supabase (PostgreSQL na nuvem — plano gratuito)
  - Banco de dados
  - Auth (login)
  - RLS (segurança por perfil)
```

---

## 4. Stack Tecnológica

| Camada | Tecnologia | Notas |
|--------|-----------|-------|
| Banco | PostgreSQL via Supabase | Plano gratuito, projeto: dozeqzrypgpdnfbpodga |
| Backend | FastAPI + Python 3.13 | Roda local com uvicorn na porta 8000 |
| Autenticação | Sessão local (localStorage 8h) | Simplificado: seleção de barbeiro sem senha |
| Frontend | React 18 + TypeScript + Vite | Porta 5173, proxy /api → 8000 |
| State | TanStack Query v5 | Cache, auto-refresh 30s, mutations |
| HTTP Client | Axios | Interceptors, retry 3x, timeout 10s |
| Styling | CSS Modules + Custom Properties | Design system com variáveis |
| Routing | React Router v6 | ProtectedRoute + Layout |
| Hospedagem futura | Railway (backend) + Vercel (front) | Gratuito para o volume |

---

## 5. Estrutura de Pastas

```
BARBEARIA/
├── 01_banco_de_dados.sql       ← DDL: 8 tabelas + views + dados iniciais
├── 02_regras_de_negocio.md     ← Documento com todas as RNs
├── 03_rls_supabase.sql         ← RLS + policies + tabela perfis + trigger
├── CONTEXTO_PROJETO.md         ← ESTE ARQUIVO
├── COMO_SUBIR.md               ← Guia rápido para subir o projeto
├── frontend-teste-simples.html ← Teste HTML + JS puro (funcional)
├── .kiro/specs/barbeiro-frontend-web/ ← Spec completo (requirements + design + tasks)
├── backend/
│   ├── .env                    ← Credenciais (NÃO committar)
│   ├── .env.example            ← Template do .env
│   ├── requirements.txt        ← Dependências Python
│   ├── main.py                 ← Entry point FastAPI
│   ├── README_backend.md       ← Instruções de setup
│   └── app/
│       ├── config.py, database.py, models.py
│       └── routers/ (agendamentos, avaliacoes, barbeiros, pagamentos, servicos)
└── barbeiro-frontend/          ← FRONTEND REACT (NOVO)
    ├── package.json            ← Deps: react 18, react-router, tanstack-query, axios
    ├── vite.config.ts          ← Proxy /api → localhost:8000, vitest config
    ├── tsconfig.json           ← Strict mode, path alias @/
    └── src/
        ├── App.tsx             ← Rotas + providers (Query, Auth, Toast)
        ├── main.tsx            ← Entry point
        ├── styles/             ← variables.css + globals.css (design system)
        ├── types/              ← api.ts + components.ts (interfaces TypeScript)
        ├── services/           ← api.ts (Axios client) + sessionManager.ts
        ├── contexts/           ← AuthContext.tsx (login/logout/sessão 8h)
        ├── hooks/              ← useAgendamentos, usePagamentos, useAuth
        ├── components/
        │   ├── ui/             ← Button, LoadingSpinner, ErrorMessage, Toast
        │   ├── layout/         ← Header, Navigation, Layout, ProtectedRoute
        │   └── features/
        │       ├── agenda/     ← AgendamentoCard, StatusBadge
        │       └── pagamentos/ ← PaymentForm
        └── screens/
            ├── LoginScreen/    ← Seleção de barbeiro
            ├── AgendaScreen/   ← Lista agendamentos + concluir atendimento
            ├── PaymentsScreen/ ← Pagamentos pendentes + formulário
            └── FinancialScreen/ ← (a criar) Resumo financeiro por período
```

---

## 6. Regras de Negócio Implementadas no Backend

| Código | Regra | Onde está |
|--------|-------|-----------|
| RN-01 | 1 agendamento por dia por cliente | agendamentos.py → _valida_um_por_dia() |
| RN-03 | Cancelamento só com 1h de antecedência | agendamentos.py → cancelar_agendamento() |
| RN-04 | Sem sobreposição de horários do barbeiro | agendamentos.py → _valida_sem_sobreposicao() |
| RN-06 | Só agenda no futuro | models.py → AgendamentoCreate.deve_ser_futuro() |
| RN-07 | Pagamento só após conclusão | pagamentos.py → registrar_pagamento() |
| RN-09 | Avaliação só após conclusão | avaliacoes.py → criar_avaliacao() |

---

## 7. Endpoints da API (localhost:8000)

| Método | Rota | Descrição |
|--------|------|-----------|
| GET | / | Health check |
| GET | /barbeiros/ | Lista barbeiros com avaliação |
| GET | /barbeiros/{id}/horarios-livres?data=YYYY-MM-DD | Slots disponíveis |
| GET | /servicos/ | Lista serviços ativos |
| POST | /agendamentos/ | Cria agendamento |
| PATCH | /agendamentos/{id}/cancelar | Cancela (1h antecedência) |
| PATCH | /agendamentos/{id}/concluir | Barbeiro conclui |
| GET | /agendamentos/barbeiro/{id} | Agenda do barbeiro |
| GET | /agendamentos/cliente/{id} | Histórico do cliente |
| POST | /pagamentos/ | Registra pagamento |
| GET | /pagamentos/barbeiro/{id}/resumo | Resumo financeiro |
| POST | /avaliacoes/ | Cliente avalia |

Documentação interativa: http://localhost:8000/docs

---

## 8. Banco de Dados — Tabelas

1. `barbeiros` — profissionais da barbearia
2. `clientes` — cadastro dos clientes
3. `servicos` — catálogo (corte, barba, combo, etc.)
4. `disponibilidade_barbeiro` — horários por dia da semana
5. `bloqueios_agenda` — folgas e indisponibilidades
6. `agendamentos` — o agendamento em si
7. `pagamentos` — registro financeiro
8. `avaliacoes` — nota 1-5 do cliente
9. `perfis` — vincula auth.users com role (cliente/barbeiro/admin)

Views: `vw_agenda_barbeiro`, `vw_financeiro_barbeiro`, `vw_historico_cliente`, `vw_barbeiros_com_avaliacao`

---

## 9. Decisões Técnicas Tomadas

- **Supabase service_role key** (formato legacy `eyJ...`) é usada no backend Python — a versão nova `sb_secret_` não funciona com supabase-py
- **Python 3.13** está na máquina — precisa versões de pacotes com wheels pré-compilados (pydantic>=2.9.2)
- **Pydantic 2.7.1 falha** no Python 3.13 Windows por tentar compilar Rust — usar 2.9.2+
- **RLS do Supabase** foi executado após as tabelas (arquivo separado 03_rls_supabase.sql)
- **Sem Node.js** na máquina ainda — precisa instalar para o Passo 3 (front-end)
- **Dia da semana no banco** usa convenção 0=Dom, 6=Sáb (diferente do Python que é 0=Seg)

---

## 10. Como Rodar o Backend

```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA\backend"
venv\Scripts\activate
uvicorn main:app --reload
```

Acessa: http://localhost:8000/docs

---

## 11. Próximo Passo (Task 8.1)

Criar tela Financeira (FinancialScreen):
- DateRangePicker para filtrar período
- Consome GET /pagamentos/barbeiro/{id}/resumo
- Cards: total cobrado, total recebido, diferença
- Distribuição por forma de pagamento (dinheiro, cartão, PIX)
- Atualiza ao mudar período
- Depois: wiring no App.tsx substituindo placeholder

**Após Task 8.1 → app do barbeiro 100% funcional (3 telas completas)**

### Próximos passos após finalizar frontend barbeiro:
1. Task 8.1 → Tela Financeira
2. Tasks opcionais (10.1-11.2) → Routing final, ErrorBoundary, responsividade, real-time
3. PWA (manifest.json + service worker) → instalar no celular
4. Deploy: Railway (backend) + Vercel (frontend)
5. App do cliente (Passo 4 do projeto original)

---

## 12. Dados de Teste Disponíveis

### Barbeiro Paulo (ID: 7c957fb3-6a71-4366-89e3-7af4214ea537)
- **Nome:** Paulo Silva
- **Bio:** Barbeiro experiente com 10+ anos
- **Horários:** Segunda a sexta: 9h às 18h, Sábado: 9h às 16h
- **Serviços ativos:** 6 (Corte simples R$25, Barba R$20, Combo R$40, etc.)

### Endpoints Testados e Funcionais
- ✅ `GET /` - Health check
- ✅ `GET /barbeiros/` - Lista Paulo com avaliações
- ✅ `GET /barbeiros/{id}/horarios-livres?data=2026-07-30` - 18 slots livres
- ✅ `GET /servicos/` - Lista 6 serviços

### Frontend de Teste
- ✅ `frontend-teste-simples.html` - Sistema completo de agendamentos HTML+JS
- ✅ Conecta à API via `http://localhost:3000` (servido pelo Python HTTP server)
- ✅ Formulário completo: seleção de barbeiro, serviços, data, horários
- ✅ Validação em tempo real e interface responsiva
- ✅ Mostra status da API (online/offline) com diagnósticos detalhados
- 🔧 Problema identificado: CORS/protocolo file:// vs http://
- 🔧 Solução implementada: Python HTTP server na porta 3000

---

## 14. Comandos Úteis para Desenvolvimento

### Iniciar o Backend
```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA\backend"
venv\Scripts\activate
uvicorn main:app --reload
```

### Servir Frontend para Testes
```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA"
python -m http.server 3000
```

### Verificar Status dos Serviços
```powershell
# Verificar backend na porta 8000
curl http://localhost:8000/

# Verificar frontend na porta 3000
curl http://localhost:3000/

# Verificar portas em uso
netstat -ano | findstr ":8000"
netstat -ano | findstr ":3000"
```

### URLs de Acesso
- **Backend API:** http://localhost:8000/
- **Documentação API:** http://localhost:8000/docs
- **Frontend Teste:** http://localhost:3000/frontend-teste-simples.html

---

## 15. Troubleshooting Comum

### "Failed to fetch" no Frontend
1. Verificar se backend está rodando (`curl http://localhost:8000/`)
2. Verificar se frontend está sendo servido via HTTP (não file://)
3. Usar `python -m http.server 3000` para servir o frontend
4. Abrir Console do navegador (F12) para logs detalhados

### Backend não inicia
1. Verificar se está no diretório correto (backend/)
2. Ativar venv (`venv\Scripts\activate`)
3. Verificar dependências (`pip install -r requirements.txt`)
4. Verificar variáveis de ambiente no .env

### CORS Issues
1. Verificar configuração no main.py (`allow_origins=["*"]`)
2. Usar HTTP server ao invés de file:// protocol
3. Verificar logs no navegador para erros específicos

---

## 16. Lições Aprendidas / Cuidados

1. **Não compartilhar chaves no chat** — regenerar no Supabase se vazar
2. **supabase-py** não aceita chaves no formato novo `sb_secret_` — usar a legacy `eyJ...` (service_role)
3. **Caminho OneDrive com espaços** causa problemas — sempre usar aspas duplas nos comandos
4. **venv deve ser criado DENTRO da pasta backend** — senão o `requirements.txt` não é encontrado
5. **Python 3.13 + Windows** — evitar pacotes que precisam compilar Rust (usar versões com wheel pronto)
6. **RLS precisa ser executado DEPOIS das tabelas** — o Supabase avisa mas não bloqueia
7. **Node.js instalado mas PATH não atualizado** — reiniciar terminal ou usar caminho completo `"C:\Program Files\nodejs\npm.cmd"`
8. **Frontend HTML simples funciona bem** — boa para testar API antes de React complexo
9. **FastAPI auto-documenta** — usar `/docs` para testar endpoints
10. **CORS configurado corretamente no FastAPI** — `allow_origins=["*"]` funciona para dev local
11. **Protocolo file:// vs http:// causa "Failed to fetch"** — SEMPRE servir via HTTP server
12. **OneDrive trava arquivos .node** — fechar Vite dev server ANTES de deletar node_modules
13. **Fechar processos node antes de npm install** — senão binários ficam locked
14. **node_modules ~300MB** — maior consumo de disco do frontend, não cresce mais após install
15. **npm cache pode acumular GB** — rodar `npm cache clean --force` periodicamente
16. **Vite HMR pode corromper com OneDrive** — se erro "Cannot find module dist.js" → deletar node_modules e reinstalar
17. **React app é web responsivo** — funciona no celular via browser, pode virar PWA/Capacitor depois
18. **Sessão barbeiro salva em localStorage** — expira em 8h, sem senha (simplificado MVP)
19. **TanStack Query v5** — API é objeto único { queryKey, queryFn, ... }, diferente do v4
20. **CSS Modules** — arquivo .module.css → classes scoped por componente, evita conflitos

---

## 17. Como Rodar em Outra Máquina

### Pré-requisitos
- Python 3.11+ (recomendado 3.13)
- Node.js 18+ (recomendado LTS)
- Git (opcional, para clonar)

### Setup Backend
```bash
cd BARBEARIA/backend
python -m venv venv
venv\Scripts\activate          # Windows
# source venv/bin/activate     # Linux/Mac
pip install -r requirements.txt

# Criar .env com as credenciais do Supabase (copiar de .env.example)
# Preencher: SUPABASE_URL, SUPABASE_KEY (service_role legacy eyJ...)

uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

### Setup Frontend
```bash
cd BARBEARIA/barbeiro-frontend
npm install
npx vite
# Abre em http://localhost:5173
```

### Acessar de outro dispositivo na mesma rede
```bash
# Backend: já escuta em 0.0.0.0 se usar --host 0.0.0.0
# Frontend: npx vite --host
# Descobre IP: ipconfig (Windows) ou ifconfig (Linux)
# Acessa: http://192.168.x.x:5173 no celular
```

### Alterar URL da API no frontend
- Arquivo: `barbeiro-frontend/src/services/api.ts`
- Linha: `constructor(baseURL = 'http://localhost:8000')`
- Trocar localhost pelo IP da máquina ou URL de produção

### Deploy Produção (futuro)
- Backend → Railway/Render (free tier)
- Frontend → Vercel/Netlify (`npm run build` → pasta `dist/`)
- Alterar baseURL no api.ts para URL do Railway
