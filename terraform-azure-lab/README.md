# 🏗️ Terraform + Azure + GitHub Actions — Lab de Aprendizagem

## 📌 O Problema (Cenário Real)

A empresa **TechStore Portugal** tem um sistema de e-commerce. Durante anos, a infraestrutura
foi criada manualmente no portal Azure por diferentes pessoas da equipa. O resultado:

| Problema | Impacto |
|---|---|
| Ninguém sabe exactamente o que existe | Custos mensais desconhecidos |
| Ambientes dev e prod diferentes | Bugs que só aparecem em produção |
| Criar um novo ambiente demora 3 dias | Lançamentos lentos |
| Sem backups configurados | Risco de perda de dados |
| Segredos hardcoded no código | Vulnerabilidade de segurança |
| Rollback impossível | Um erro destrói tudo |

**O desafio:** Recriar toda a infraestrutura como código (IaC) com Terraform,
ligado ao GitHub, com deploy automático a cada push.

---

## ✅ A Solução — O que este Lab Implementa

```
GitHub Push → GitHub Actions → Terraform Plan/Apply → Azure
```

### Infraestrutura provisionada automaticamente:

```
📦 Resource Group
├── 🌐 Virtual Network (10.0.0.0/16)
│   ├── Subnet Pública  (10.0.1.0/24) → App Service
│   └── Subnet Privada  (10.0.2.0/24) → Base de Dados
├── 🔒 Key Vault (segredos da aplicação)
├── 💾 Storage Account (ficheiros e backups)
├── 🚀 App Service Plan + Web App (a aplicação)
├── 🗄️ Azure SQL Database (dados)
├── 📊 Application Insights (monitorização)
└── 🔔 Action Group + Alerts (alertas automáticos)
```

---

## 🗂️ Estrutura do Projecto

```
terraform-azure-lab/
├── README.md
├── .github/
│   └── workflows/
│       ├── terraform-plan.yml      # PR → mostra o plano
│       └── terraform-apply.yml     # merge main → aplica
├── environments/
│   ├── dev/                        # Ambiente de desenvolvimento
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars
│   └── prod/                       # Ambiente de produção
│       ├── main.tf
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars
└── modules/
    ├── networking/                  # VNet, Subnets, NSGs
    ├── compute/                     # App Service, Web App
    ├── storage/                     # Storage Account, Key Vault
    └── monitoring/                  # App Insights, Alertas
```

---

## 🚀 Como Usar

### 1. Pré-requisitos
```bash
# Instalar Terraform
brew install terraform          # macOS
winget install HashiCorp.Terraform  # Windows
sudo apt install terraform      # Ubuntu

# Instalar Azure CLI
brew install azure-cli
az login
```

### 2. Configurar credenciais Azure no GitHub
No GitHub → Settings → Secrets → Actions, adicionar:
- `AZURE_CLIENT_ID`
- `AZURE_CLIENT_SECRET`
- `AZURE_SUBSCRIPTION_ID`
- `AZURE_TENANT_ID`

```bash
# Criar Service Principal no Azure
az ad sp create-for-rbac \
  --name "terraform-github-actions" \
  --role="Contributor" \
  --scopes="/subscriptions/SEU_SUBSCRIPTION_ID" \
  --sdk-auth
```

### 3. Criar Storage para o State Terraform
```bash
# Executar uma vez antes de tudo
az group create --name rg-terraform-state --location westeurope
az storage account create \
  --name stterraformstate$RANDOM \
  --resource-group rg-terraform-state \
  --sku Standard_LRS
az storage container create \
  --name tfstate \
  --account-name SEU_STORAGE_ACCOUNT
```

### 4. Primeiro deploy manual (dev)
```bash
cd environments/dev
terraform init
terraform plan
terraform apply
```

### 5. Deploy automático (a partir daqui é tudo automático!)
```bash
git add .
git commit -m "feat: add new feature"
git push origin main   # → GitHub Actions faz o apply automaticamente
```

---

## 🧠 Conceitos que vais aprender

1. **Providers** — Como o Terraform fala com o Azure
2. **Resources** — Cada recurso Azure declarado como código
3. **Variables** — Parametrizar para dev/prod
4. **Outputs** — Exportar valores (URLs, IPs, etc.)
5. **Modules** — Reutilizar código (como funções)
6. **State** — Como o Terraform sabe o que já existe
7. **Remote State** — Guardar o state no Azure (colaboração)
8. **Workspaces** — Múltiplos ambientes com o mesmo código
9. **Data Sources** — Ler recursos existentes no Azure
10. **Lifecycle Rules** — Controlar criação/destruição de recursos
