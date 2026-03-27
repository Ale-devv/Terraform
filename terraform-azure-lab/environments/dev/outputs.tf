# =============================================================================
# OUTPUTS do ambiente dev
# Valores exportados após o terraform apply — úteis para CI/CD da aplicação
# =============================================================================

output "resource_group_name" {
  description = "Nome do Resource Group criado"
  value       = azurerm_resource_group.main.name
}

output "app_service_url" {
  description = "URL pública da aplicação"
  value       = module.compute.app_service_url
}

output "app_service_id" {
  description = "ID do App Service (para pipelines de deploy da aplicação)"
  value       = module.compute.app_service_id
}

output "sql_server_fqdn" {
  description = "FQDN do SQL Server (para connection strings)"
  value       = module.compute.sql_server_fqdn
}

output "sql_database_name" {
  value = module.compute.sql_database_name
}

output "key_vault_uri" {
  description = "URI do Key Vault"
  value       = module.storage.key_vault_uri
}

output "storage_account_name" {
  description = "Nome do Storage Account (para upload de ficheiros)"
  value       = module.storage.storage_account_name
}

output "app_insights_instrumentation_key" {
  description = "Instrumentation Key do Application Insights"
  value       = module.monitoring.app_insights_instrumentation_key
  sensitive   = true
}

output "app_insights_connection_string" {
  description = "Connection String do Application Insights"
  value       = module.monitoring.app_insights_connection_string
  sensitive   = true
}

output "vnet_id" {
  value = module.networking.vnet_id
}

output "log_analytics_workspace_id" {
  value = module.monitoring.log_analytics_workspace_id
}

# Resumo útil após apply
output "deploy_summary" {
  description = "Resumo dos recursos criados"
  value = {
    ambiente        = var.environment
    regiao          = var.location
    url_aplicacao   = module.compute.app_service_url
    resource_group  = azurerm_resource_group.main.name
    base_de_dados   = module.compute.sql_server_fqdn
    storage         = module.storage.storage_account_name
    key_vault       = module.storage.key_vault_uri
  }
}
