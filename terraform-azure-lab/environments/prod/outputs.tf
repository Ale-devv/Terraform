output "resource_group_name" { value = azurerm_resource_group.main.name }
output "app_service_url"     { value = module.compute.app_service_url }
output "app_service_id"      { value = module.compute.app_service_id }
output "sql_server_fqdn"     { value = module.compute.sql_server_fqdn }
output "sql_database_name"   { value = module.compute.sql_database_name }
output "key_vault_uri"       { value = module.storage.key_vault_uri }
output "storage_account_name" { value = module.storage.storage_account_name }

output "app_insights_instrumentation_key" {
  value     = module.monitoring.app_insights_instrumentation_key
  sensitive = true
}

output "deploy_summary" {
  value = {
    ambiente       = var.environment
    regiao         = var.location
    url_aplicacao  = module.compute.app_service_url
    resource_group = azurerm_resource_group.main.name
    base_de_dados  = module.compute.sql_server_fqdn
    storage        = module.storage.storage_account_name
  }
}
