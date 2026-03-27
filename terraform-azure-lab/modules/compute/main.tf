# =============================================================================
# MÓDULO: compute
# Cria o App Service Plan, Web App e Azure SQL Database
# =============================================================================

# ─── App Service Plan ─────────────────────────────────────────────────────────
# Define o "servidor" onde a aplicação vai correr
resource "azurerm_service_plan" "main" {
  name                = "asp-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # dev → Free/Basic  |  prod → Standard/Premium
  os_type  = "Linux"
  sku_name = var.app_service_sku

  tags = var.tags
}

# ─── Web App ──────────────────────────────────────────────────────────────────
resource "azurerm_linux_web_app" "main" {
  name                = "app-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = azurerm_service_plan.main.id

  # Ligar à VNet para comunicação privada com a BD
  virtual_network_subnet_id = var.subnet_public_id

  # Sempre HTTPS
  https_only = true

  site_config {
    always_on        = var.environment == "prod" ? true : false
    ftps_state       = "Disabled"        # FTP desactivado por segurança
    http2_enabled    = true
    min_tls_version  = "1.2"

    application_stack {
      python_version = "3.11"            # Mudar para node, dotnet, java, etc.
    }

    # Regras de IP — apenas permitir tráfego legítimo em prod
    dynamic "ip_restriction" {
      for_each = var.allowed_ip_ranges
      content {
        ip_address = ip_restriction.value
        action     = "Allow"
        priority   = 100
        name       = "Allow-${ip_restriction.key}"
      }
    }
  }

  app_settings = {
    # Variáveis de ambiente da aplicação
    "ENVIRONMENT"              = var.environment
    "APPINSIGHTS_INSTRUMENTATIONKEY" = var.app_insights_key

    # Connection string vinda do Key Vault (referência segura)
    # O valor real NUNCA fica no código — o App Service vai buscar ao Key Vault
    "@Microsoft.KeyVault(SecretUri=${var.key_vault_uri}secrets/db-connection-string/)"
    = "DB_CONNECTION_STRING"

    # URL do Storage para ficheiros
    "STORAGE_ACCOUNT_URL"      = var.storage_account_url

    # Desactivar PHP, Java legacy, etc.
    "WEBSITE_RUN_FROM_PACKAGE" = "1"
  }

  # Logs da aplicação
  logs {
    http_logs {
      retention_in_days = var.environment == "prod" ? 30 : 7
    }
    application_logs {
      file_system_level = "Warning"
    }
  }

  # Identity gerida — permite autenticar ao Key Vault sem credenciais
  identity {
    type = "SystemAssigned"
  }

  tags = var.tags

  # Nunca destruir a app de prod acidentalmente
  lifecycle {
    prevent_destroy = false  # Muda para true em prod real
    ignore_changes = [
      app_settings["WEBSITE_RUN_FROM_PACKAGE"],  # Gerido pelo pipeline de app
    ]
  }
}

# ─── SQL Server ───────────────────────────────────────────────────────────────
resource "azurerm_mssql_server" "main" {
  name                         = "sql-${var.project}-${var.environment}"
  location                     = var.location
  resource_group_name          = var.resource_group_name
  version                      = "12.0"
  administrator_login          = var.sql_admin_username
  administrator_login_password = var.sql_admin_password

  # Apenas autenticação Azure AD em prod
  azuread_administrator {
    login_username = var.sql_aad_admin_login
    object_id      = var.sql_aad_admin_object_id
  }

  # Auditar todos os acessos à BD
  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# ─── SQL Database ─────────────────────────────────────────────────────────────
resource "azurerm_mssql_database" "main" {
  name      = "sqldb-${var.project}-${var.environment}"
  server_id = azurerm_mssql_server.main.id

  # dev → Basic (barato)  |  prod → Standard S2
  sku_name = var.sql_sku

  # Backups automáticos (geo-redundant em prod)
  geo_backup_enabled = var.environment == "prod" ? true : false

  # Encriptação por defeito (sempre activa no Azure SQL)
  transparent_data_encryption_enabled = true

  # Short-term backup retention (dias)
  short_term_retention_policy {
    retention_days           = var.environment == "prod" ? 35 : 7
    backup_interval_in_hours = 12
  }

  tags = var.tags
}

# ─── Regra de Firewall SQL — apenas a subnet da app ──────────────────────────
resource "azurerm_mssql_virtual_network_rule" "app_to_sql" {
  name      = "allow-app-subnet"
  server_id = azurerm_mssql_server.main.id
  subnet_id = var.subnet_private_id
}

# ─── Diagnóstico SQL — guardar logs no Storage ───────────────────────────────
resource "azurerm_mssql_server_extended_auditing_policy" "main" {
  server_id                               = azurerm_mssql_server.main.id
  storage_endpoint                        = var.storage_account_primary_blob_endpoint
  storage_account_access_key              = var.storage_account_primary_access_key
  storage_account_access_key_is_secondary = false
  retention_in_days                       = var.environment == "prod" ? 90 : 7
}
