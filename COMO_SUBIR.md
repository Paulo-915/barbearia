# Como Subir o Projeto Barbearia (Passo a Passo)

## Pré-requisitos
- Python 3.13 instalado
- Pasta do projeto: `C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA`

---

## Passo 1: Abrir Terminal (PowerShell)

Abra **2 terminais** separados (um pro backend, outro pro frontend).

---

## Passo 2: Subir o Backend (Terminal 1)

```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA\backend"
venv\Scripts\activate
uvicorn main:app --reload
```

**Resultado esperado:**
```
INFO:     Uvicorn running on http://127.0.0.1:8000
INFO:     Started reloader process
```

**Testar:** Abra http://localhost:8000/docs no browser → deve aparecer Swagger.

---

## Passo 3: Servir o Frontend (Terminal 2)

```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA"
python -m http.server 3000
```

**Resultado esperado:**
```
Serving HTTP on :: port 3000 (http://[::]:3000/) ...
```

---

## Passo 4: Acessar no Browser

Abrir: **http://localhost:3000/frontend-teste-simples.html**

Deve mostrar:
- 🟢 API Online (no topo)
- Formulário de agendamento com barbeiro Paulo listado

---

## Resumo Rápido (Copiar e Colar)

### Terminal 1 — Backend:
```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA\backend" ; venv\Scripts\activate ; uvicorn main:app --reload
```

### Terminal 2 — Frontend:
```powershell
cd "C:\Users\9002484\OneDrive - Elo Participações LTDA\Documentos\PROJECTS\BARBEARIA" ; python -m http.server 3000
```

### Browser:
```
http://localhost:3000/frontend-teste-simples.html
```

---

## Troubleshooting

| Problema | Causa | Solução |
|----------|-------|---------|
| "Failed to fetch" | Abriu HTML direto (file://) | Use http://localhost:3000 |
| "Failed to fetch" | Backend não está rodando | Verificar Terminal 1 |
| Porta em uso | Processo anterior não morreu | `netstat -ano \| findstr ":8000"` → `taskkill /PID <pid> /F` |
| venv não ativa | Path errado | Verificar que está dentro de `backend/` |

### Verificar se portas estão livres:
```powershell
netstat -ano | findstr ":8000"
netstat -ano | findstr ":3000"
```

### Matar processo travado numa porta:
```powershell
# Achar PID
netstat -ano | findstr ":8000"
# Matar (substitua 12345 pelo PID real)
taskkill /PID 12345 /F
```

---

## URLs Importantes

| Serviço | URL |
|---------|-----|
| Backend API | http://localhost:8000/ |
| Swagger (testar endpoints) | http://localhost:8000/docs |
| Frontend HTML | http://localhost:3000/frontend-teste-simples.html |
| Barbeiros | http://localhost:8000/barbeiros/ |
| Serviços | http://localhost:8000/servicos/ |

---

## Ordem de Inicialização

1. Backend PRIMEIRO (porta 8000)
2. Frontend DEPOIS (porta 3000)
3. Browser POR ÚLTIMO

**NUNCA abra o HTML direto no explorador de arquivos (file://) — sempre via http://localhost:3000**
