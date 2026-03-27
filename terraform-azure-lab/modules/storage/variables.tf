# variables.tf
variable "project" { type = string }
variable "environment" { type = string }
variable "location" { type = string; default = "West Europe" }
variable "resource_group_name" { type = string }
variable "app_service_principal_id" {
  description = "Principal ID da Managed Identity da Web App"
  type        = string
}
variable "sql_server_fqdn" { type = string }
variable "sql_database_name" { type = string }
variable "sql_admin_username" { type = string }
variable "sql_admin_password" { type = string; sensitive = true }
variable "key_vault_allowed_ips" {
  description = "IPs permitidos no Key Vault (vazio = todos em dev)"
  type        = list(string)
  default     = []
}
variable "tags" { type = map(string); default = {} }
