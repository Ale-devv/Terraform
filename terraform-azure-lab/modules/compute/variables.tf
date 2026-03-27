variable "project" {
  type = string
}

variable "environment" {
  type = string
}

variable "location" {
  type    = string
  default = "West Europe"
}

variable "resource_group_name" {
  type = string
}

variable "subnet_public_id" {
  description = "ID da subnet pública para o App Service"
  type        = string
}

variable "subnet_private_id" {
  description = "ID da subnet privada para o SQL Server"
  type        = string
}

variable "app_service_sku" {
  description = "SKU do App Service Plan. B1=Basic, S2=Standard, P2v3=Premium"
  type        = string
  default     = "B1"
  validation {
    condition     = contains(["F1", "B1", "B2", "S1", "S2", "P1v3", "P2v3"], var.app_service_sku)
    error_message = "SKU inválido. Usa: F1, B1, B2, S1, S2, P1v3, P2v3"
  }
}

variable "allowed_ip_ranges" {
  description = "Mapa de IPs permitidos (nome => CIDR)"
  type        = map(string)
  default     = {}
}

variable "app_insights_key" {
  description = "Instrumentation Key do Application Insights"
  type        = string
  sensitive   = true
}

variable "key_vault_uri" {
  description = "URI do Key Vault (ex: https://kv-nome.vault.azure.net/)"
  type        = string
}

variable "storage_account_url" {
  description = "URL do Storage Account"
  type        = string
}

variable "storage_account_primary_blob_endpoint" {
  description = "Endpoint primário do Blob Storage (para auditorias SQL)"
  type        = string
}

variable "storage_account_primary_access_key" {
  description = "Access key do Storage Account (para auditorias SQL)"
  type        = string
  sensitive   = true
}

variable "sql_sku" {
  description = "SKU da base de dados SQL. Basic=dev, S2=prod"
  type        = string
  default     = "Basic"
}

variable "sql_admin_username" {
  description = "Username do administrador SQL (não usar 'admin' ou 'sa')"
  type        = string
  default     = "sqladminuser"
}

variable "sql_admin_password" {
  description = "Password do administrador SQL"
  type        = string
  sensitive   = true
}

variable "sql_aad_admin_login" {
  description = "Login do administrador Azure AD para o SQL"
  type        = string
}

variable "sql_aad_admin_object_id" {
  description = "Object ID do utilizador/grupo Azure AD administrador do SQL"
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
