output "app_service_id" {
  value = azurerm_linux_web_app.main.id
}

output "app_service_url" {
  description = "URL pública da Web App"
  value       = "https://${azurerm_linux_web_app.main.default_hostname}"
}

output "app_service_principal_id" {
  description = "Object ID da Managed Identity da Web App (para dar acesso ao Key Vault)"
  value       = azurerm_linux_web_app.main.identity[0].principal_id
}

output "sql_server_fqdn" {
  description = "FQDN do SQL Server"
  value       = azurerm_mssql_server.main.fully_qualified_domain_name
}

output "sql_database_name" {
  value = azurerm_mssql_database.main.name
}

output "sql_server_id" {
  value = azurerm_mssql_server.main.id
}
