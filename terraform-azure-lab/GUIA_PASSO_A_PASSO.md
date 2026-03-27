# 📖 GUIA PASSO A PASSO — Terraform + Azure + GitHub Actions

## ─────────────────────────────────────────────────────────────────────────────
## FASE 1 — Preparação (apenas uma vez)
## ─────────────────────────────────────────────────────────────────────────────

### 1.1 Instalar ferramentas

# macOS
brew install terraform azure-cli git

# Windows (PowerShell como Admin)
winget install HashiCorp.Terraform Microsoft.AzureCLI Git.Git

# Ubuntu/Debian
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash


### 1.2 Login no Azure

az login
# Abre o browser para autenticação

# Ver as tuas subscriptions
az account list --output table

# Seleccionar a subscription correcta
az account set --subscription "SEU_SUBSCRIPTION_ID"

# Confirmar
az account show


### 1.3 Criar Service Principal para o GitHub Actions
# Este SP é a "conta de serviço" que o GitHub usa para falar com o Azure

SUBSCRIPTION_ID=$(az account show --query id --output tsv)

az ad sp create-for-rbac \
  --name "sp-terraform-github-techstore" \
  --role="Contributor" \
  --scopes="/subscriptions/$SUBSCRIPTION_ID" \
  --json-auth

# Guarda o output! Parece isto:
# {
#   "clientId":       "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",   ← AZURE_CLIENT_ID
#   "clientSecret":   "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx", ← AZURE_CLIENT_SECRET
#   "subscriptionId": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",   ← AZURE_SUBSCRIPTION_ID
#   "tenantId":       "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"    ← AZURE_TENANT_ID
# }


### 1.4 Criar Storage Account para o Terraform State
# O state fica aqui em vez de localmente — essencial para trabalho em equipa

RESOURCE_GROUP="rg-terraform-state"
LOCATION="westeurope"
# Nome tem de ser único globalmente — usa um sufixo aleatório
STORAGE_ACCOUNT="stterraformstate$(openssl rand -hex 4)"

az group create \
  --name $RESOURCE_GROUP \
  --location $LOCATION

az storage account create \
  --name $STORAGE_ACCOUNT \
  --resource-group $RESOURCE_GROUP \
  --location $LOCATION \
  --sku Standard_LRS \
  --kind StorageV2

az storage container create \
  --name tfstate \
  --account-name $STORAGE_ACCOUNT

echo "✅ Storage Account criado: $STORAGE_ACCOUNT"
echo "👉 Actualiza o backend em environments/dev/main.tf e environments/prod/main.tf"


## ─────────────────────────────────────────────────────────────────────────────
## FASE 2 — Configurar o Repositório GitHub
## ─────────────────────────────────────────────────────────────────────────────

### 2.1 Criar repositório e fazer push

git init
git add .
git commit -m "feat: initial terraform infrastructure"
git branch -M main
git remote add origin https://github.com/SEU_USER/terraform-azure-lab.git
git push -u origin main


### 2.2 Adicionar Secrets no GitHub
# GitHub → Repository → Settings → Secrets and variables → Actions → New secret

# Adicionar estes 4 secrets com os valores do Service Principal (passo 1.3):
#   AZURE_CLIENT_ID       → clientId
#   AZURE_CLIENT_SECRET   → clientSecret
#   AZURE_SUBSCRIPTION_ID → subscriptionId
#   AZURE_TENANT_ID       → tenantId


### 2.3 Configurar Environments no GitHub (para aprovação manual em prod)
# GitHub → Repository → Settings → Environments → New environment
#
# Criar "dev":
#   - Sem aprovação necessária
#
# Criar "prod":
#   - Required reviewers: adicionar o teu utilizador
#   - ✅ Agora qualquer deploy para prod precisa de aprovação manual!


## ─────────────────────────────────────────────────────────────────────────────
## FASE 3 — Primeiro Deploy (manual, para aprender)
## ─────────────────────────────────────────────────────────────────────────────

### 3.1 Editar terraform.tfvars com os teus dados
# Abrir environments/dev/terraform.tfvars e preencher:
#   - owner_email
#   - sql_aad_admin_login
#   - sql_aad_admin_object_id (ver comando abaixo)
#   - Actualizar storage_account_name no backend (main.tf)

# Obter o teu Object ID no Azure AD
az ad user show --id teu-email@empresa.pt --query id --output tsv


### 3.2 Definir a password do SQL como variável de ambiente
# (nunca meter passwords em ficheiros!)

export TF_VAR_sql_admin_password="MinhaPasswordForte123!"


### 3.3 Inicializar o Terraform

cd environments/dev
terraform init

# Deverás ver:
# ✅ Terraform has been successfully initialized!
# ✅ Backend "azurerm" initialized


### 3.4 Ver o que vai ser criado

terraform plan

# Lê com atenção!
# + resource → vai ser CRIADO
# ~ resource → vai ser MODIFICADO
# - resource → vai ser DESTRUÍDO (cuidado!)


### 3.5 Aplicar a infraestrutura

terraform apply

# O Terraform pede confirmação: escreve "yes"
# Aguardar ~5-10 minutos...
# No final aparece o "deploy_summary" com todos os detalhes


### 3.6 Ver os outputs

terraform output
terraform output app_service_url
terraform output -json deploy_summary


## ─────────────────────────────────────────────────────────────────────────────
## FASE 4 — Fluxo de Trabalho do Dia a Dia (automático!)
## ─────────────────────────────────────────────────────────────────────────────

### 4.1 Fazer uma alteração (ex: mudar o SKU da app)

# Editar environments/dev/terraform.tfvars:
#   app_service_sku = "B2"   # era B1

# Criar uma branch
git checkout -b feat/upgrade-app-service-sku

# Commitar
git add environments/dev/terraform.tfvars
git commit -m "feat: upgrade App Service SKU to B2 for better performance"
git push origin feat/upgrade-app-service-sku


### 4.2 Abrir Pull Request no GitHub
# → O GitHub Actions executa automaticamente o terraform plan
# → O plano aparece como comentário no PR
# → Revisas o que vai mudar
# → Aprovares o PR


### 4.3 Merge para main
# → O GitHub Actions executa automaticamente o terraform apply
# → Infraestrutura actualizada em ~2 minutos!
# → Recebes o resumo no GitHub Actions summary


## ─────────────────────────────────────────────────────────────────────────────
## COMANDOS ÚTEIS para aprendizagem
## ─────────────────────────────────────────────────────────────────────────────

# Ver todos os recursos geridos pelo Terraform
terraform state list

# Ver detalhes de um recurso específico
terraform state show module.networking.azurerm_virtual_network.main

# Importar um recurso existente no Azure para o state
terraform import azurerm_resource_group.main /subscriptions/SUB_ID/resourceGroups/NOME_RG

# Remover um recurso do state (sem destruir no Azure)
terraform state rm module.monitoring.azurerm_application_insights.main

# Formatar o código
terraform fmt -recursive

# Validar sintaxe
terraform validate

# Ver o grafo de dependências (instalar graphviz)
terraform graph | dot -Tpng > grafo.png

# Destruir TUDO (cuidado! Só para dev/lab)
terraform destroy

# Destruir apenas um módulo
terraform destroy -target=module.monitoring

# Actualizar providers para versões mais recentes
terraform init -upgrade


## ─────────────────────────────────────────────────────────────────────────────
## EXERCÍCIOS PRÁTICOS para aprender
## ─────────────────────────────────────────────────────────────────────────────

# 🟢 Nível 1 — Básico
#   1. Alterar a região de "West Europe" para "North Europe" e fazer plan
#   2. Adicionar uma nova tag "Team: Backend" a todos os recursos
#   3. Mudar a retenção de logs de 7 para 14 dias no dev

# 🟡 Nível 2 — Intermédio
#   4. Adicionar um segundo Storage Container chamado "exports"
#   5. Criar um alerta para quando o Storage ultrapassa 80% da quota
#   6. Adicionar um deployment slot "staging" ao App Service

# 🔴 Nível 3 — Avançado
#   7. Criar um módulo novo para uma Azure Cache for Redis
#   8. Implementar auto-scaling no App Service com regras de CPU e requests
#   9. Adicionar Azure Front Door como CDN/WAF à frente do App Service
#  10. Configurar geo-replicação do SQL para uma segunda região
