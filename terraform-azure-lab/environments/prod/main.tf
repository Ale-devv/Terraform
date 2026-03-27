# =============================================================================
# AMBIENTE: prod
# Configuração de produção — recursos maiores, redundância, protecções activas
# =============================================================================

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

  # State separado do dev — isolamento total entre ambientes
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "SUBSTITUIR_PELO_TEU_STORAGE"
    container_name       = "tfstate"
    key                  = "prod/terraform.tfstate"   # ← chave diferente do dev!
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false  # PROD: nunca purgar — proteção extra
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = true  # PROD: bloquear destroy acidental
    }
  }
}

resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

locals {
  project_full = "${var.project}-${random_string.suffix.result}"

  common_tags = {
    Environment = var.environment
    Project     = var.project
    ManagedBy   = "Terraform"
    Repository  = "https://github.com/SEU_USER/terraform-azure-lab"
    Owner       = var.owner_email
    CostCenter  = var.cost_center
    Criticality = "High"   # Tag extra em prod para alertas e billing
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.project_full}-${var.environment}"
  location = var.location
  tags     = local.common_tags

  # PROD: impedir destruição acidental via Terraform
  lifecycle {
    prevent_destroy = true
  }
}

data "azurerm_client_config" "current" {}

module "monitoring" {
  source = "../../modules/monitoring"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  app_service_id      = module.compute.app_service_id
  app_service_plan_id = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${azurerm_resource_group.main.name}/providers/Microsoft.Web/serverfarms/asp-${local.project_full}-${var.environment}"
  alert_email_receivers = var.alert_emails
  tags                = local.common_tags

  depends_on = [azurerm_resource_group.main]
}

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

module "storage" {
  source = "../../modules/storage"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name

  app_service_principal_id = try(module.compute.app_service_principal_id, "")
  sql_server_fqdn          = try(module.compute.sql_server_fqdn, "")
  sql_database_name        = try(module.compute.sql_database_name, "")
  sql_admin_username       = var.sql_admin_username
  sql_admin_password       = var.sql_admin_password
  key_vault_allowed_ips    = var.key_vault_allowed_ips
  tags                     = local.common_tags

  depends_on = [azurerm_resource_group.main]
}

module "compute" {
  source = "../../modules/compute"

  project             = local.project_full
  environment         = var.environment
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name

  subnet_public_id  = module.networking.subnet_public_id
  subnet_private_id = module.networking.subnet_private_id

  # PROD: SKU mais potente
  app_service_sku = var.app_service_sku

  app_insights_key                      = module.monitoring.app_insights_instrumentation_key
  key_vault_uri                         = module.storage.key_vault_uri
  storage_account_url                   = module.storage.storage_account_url
  storage_account_primary_blob_endpoint = module.storage.storage_account_primary_blob_endpoint
  storage_account_primary_access_key    = module.storage.storage_account_primary_access_key

  sql_sku                  = var.sql_sku
  sql_admin_username       = var.sql_admin_username
  sql_admin_password       = var.sql_admin_password
  sql_aad_admin_login      = var.sql_aad_admin_login
  sql_aad_admin_object_id  = var.sql_aad_admin_object_id

  # PROD: Só permite tráfego do Cloudflare e IPs conhecidos
  allowed_ip_ranges = var.allowed_ip_ranges

  tags = local.common_tags

  depends_on = [module.networking, module.storage]
}
