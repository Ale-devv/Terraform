# =============================================================================
# AMBIENTE: dev
# Orquestra todos os módulos para criar o ambiente de desenvolvimento
# =============================================================================

# ─── Provider Azure ───────────────────────────────────────────────────────────
terraform {
  required_version = ">= 1.7.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Backend remoto — o state fica no Azure Storage (partilhado pela equipa)
  # IMPORTANTE: Criar o storage account manualmente antes do primeiro terraform init
  # Ver README.md → secção "Criar Storage para o State"
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "SUBSTITUIR_PELO_TEU_STORAGE"   # ← alterar aqui
    container_name       = "tfstate"
    key                  = "dev/terraform.tfstate"
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = true   # Dev: limpar completamente ao destroy
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = false  # Dev: permitir destruir tudo
    }
  }
}

# ─── Sufixo aleatório para nomes únicos globalmente ───────────────────────────
resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

locals {
  # Prefixo usado em todos os recursos
  project_full = "${var.project}-${random_string.suffix.result}"

  # Tags aplicadas em TODOS os recursos (boa prática para controlo de custos)
  common_tags = {
    Environment  = var.environment
    Project      = var.project
    ManagedBy    = "Terraform"
    Repository   = "https://github.com/SEU_USER/terraform-azure-lab"
    Owner        = var.owner_email
    CostCenter   = var.cost_center
  }
}

# ─── Resource Group ───────────────────────────────────────────────────────────
resource "azurerm_resource_group" "main" {
  name     = "rg-${local.project_full}-${var.environment}"
  location = var.location
  tags     = local.common_tags
}

# ─── Módulo: Monitoring (criado primeiro — outros módulos precisam do App Insights) ──
module "monitoring" {
  source = "../../modules/monitoring"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name

  # Placeholder até o compute existir — actualizado depois
  app_service_id      = module.compute.app_service_id
  app_service_plan_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${azurerm_resource_group.main.name}/providers/Microsoft.Web/serverfarms/asp-${local.project_full}-${var.environment}"

  alert_email_receivers = var.alert_emails
  tags                  = local.common_tags

  depends_on = [azurerm_resource_group.main]
}

# ─── Módulo: Networking ───────────────────────────────────────────────────────
module "networking" {
  source = "../../modules/networking"

  project               = local.project_full
  environment           = var.environment
  location              = var.location
  resource_group_name   = azurerm_resource_group.main.name
  vnet_address_space    = var.vnet_address_space
  subnet_public_prefix  = var.subnet_public_prefix
  subnet_private_prefix = var.subnet_private_prefix
  tags                  = local.common_tags

  depends_on = [azurerm_resource_group.main]
}

# ─── Data Source: configuração do cliente Terraform ──────────────────────────
data "azurerm_client_config" "current" {}

# ─── Módulo: Compute (App Service + SQL) ─────────────────────────────────────
module "compute" {
  source = "../../modules/compute"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name

  subnet_public_id  = module.networking.subnet_public_id
  subnet_private_id = module.networking.subnet_private_id

  app_service_sku = var.app_service_sku
  app_insights_key = module.monitoring.app_insights_instrumentation_key
  key_vault_uri   = module.storage.key_vault_uri
  storage_account_url = module.storage.storage_account_url

  storage_account_primary_blob_endpoint = module.storage.storage_account_primary_blob_endpoint
  storage_account_primary_access_key    = module.storage.storage_account_primary_access_key

  sql_sku                  = var.sql_sku
  sql_admin_username       = var.sql_admin_username
  sql_admin_password       = var.sql_admin_password
  sql_aad_admin_login      = var.sql_aad_admin_login
  sql_aad_admin_object_id  = var.sql_aad_admin_object_id

  tags = local.common_tags

  depends_on = [module.networking, module.storage]
}

# ─── Módulo: Storage (Key Vault + Storage Account) ───────────────────────────
# Criado antes do Compute porque o Compute precisa do Key Vault URI
module "storage" {
  source = "../../modules/storage"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name

  # Managed Identity da Web App — preenchida após o compute ser criado
  # Na primeira execução usa um placeholder; o Terraform resolve na segunda passagem
  app_service_principal_id = try(module.compute.app_service_principal_id, "")

  sql_server_fqdn    = try(module.compute.sql_server_fqdn, "")
  sql_database_name  = try(module.compute.sql_database_name, "")
  sql_admin_username = var.sql_admin_username
  sql_admin_password = var.sql_admin_password

  tags = local.common_tags

  depends_on = [azurerm_resource_group.main]
}
