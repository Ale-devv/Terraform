# =============================================================================
# MÓDULO: storage
# Cria o Key Vault (segredos) e Storage Account (ficheiros/backups)
# =============================================================================

# Necessário para obter o Tenant ID actual
data "azurerm_client_config" "current" {}

# ─── Key Vault ────────────────────────────────────────────────────────────────
# Cofre de segredos — nenhuma credencial no código a partir daqui
resource "azurerm_key_vault" "main" {
  name                = "kv-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = data.azurerm_client_config.current.tenant_id

  # Standard = software-protected  |  Premium = HSM-protected
  sku_name = "standard"

  # Protecção contra eliminação acidental
  soft_delete_retention_days  = var.environment == "prod" ? 90 : 7
  purge_protection_enabled    = var.environment == "prod" ? true : false
  enable_rbac_authorization   = true   # Usar RBAC em vez de Access Policies

  # Em prod, bloquear acesso público — apenas via Private Endpoint
  network_acls {
    default_action = var.environment == "prod" ? "Deny" : "Allow"
    bypass         = "AzureServices"
    ip_rules       = var.key_vault_allowed_ips
  }

  tags = var.tags
}

# ─── Permissão Key Vault → Web App (Managed Identity) ────────────────────────
# A Web App pode ler segredos mas não escrever nem apagar
resource "azurerm_role_assignment" "webapp_keyvault_reader" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.app_service_principal_id
}

# ─── Permissão Key Vault → Terraform (para criar segredos) ────────────────────
resource "azurerm_role_assignment" "terraform_keyvault_admin" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# ─── Segredo: Connection String da BD ─────────────────────────────────────────
# O Terraform cria o segredo — a app lê-o sem nunca ver o valor
resource "azurerm_key_vault_secret" "db_connection_string" {
  name         = "db-connection-string"
  key_vault_id = azurerm_key_vault.main.id

  # Constrói a connection string a partir dos outputs do módulo compute
  value = "Server=tcp:${var.sql_server_fqdn},1433;Database=${var.sql_database_name};User ID=${var.sql_admin_username};Password=${var.sql_admin_password};Encrypt=true;TrustServerCertificate=false;Connection Timeout=30;"

  # Expiração automática em prod (rotação forçada)
  expiration_date = var.environment == "prod" ? timeadd(timestamp(), "8760h") : null  # 1 ano

  depends_on = [azurerm_role_assignment.terraform_keyvault_admin]

  tags = var.tags
}

# ─── Storage Account ──────────────────────────────────────────────────────────
resource "azurerm_storage_account" "main" {
  name                = "st${replace(var.project, "-", "")}${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  account_tier             = "Standard"
  account_replication_type = var.environment == "prod" ? "GRS" : "LRS"
  # LRS = Local Redundant  |  GRS = Geo-Redundant (prod: sobrevive a falha de datacenter)

  # Segurança
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false  # Sem blobs públicos

  # Soft delete — recuperar ficheiros eliminados acidentalmente
  blob_properties {
    delete_retention_policy {
      days = var.environment == "prod" ? 30 : 7
    }
    container_delete_retention_policy {
      days = var.environment == "prod" ? 30 : 7
    }
    versioning_enabled = var.environment == "prod" ? true : false
  }

  tags = var.tags
}

# ─── Containers no Storage ────────────────────────────────────────────────────
resource "azurerm_storage_container" "uploads" {
  name                  = "uploads"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

resource "azurerm_storage_container" "backups" {
  name                  = "backups"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

# ─── Permissão Storage → Web App ──────────────────────────────────────────────
resource "azurerm_role_assignment" "webapp_storage_contributor" {
  scope                = azurerm_storage_account.main.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.app_service_principal_id
}
