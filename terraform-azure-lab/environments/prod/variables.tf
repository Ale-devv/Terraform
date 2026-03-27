variable "project" { type = string; default = "techstore" }
variable "environment" { type = string; default = "prod" }
variable "location" { type = string; default = "West Europe" }
variable "owner_email" { type = string }
variable "cost_center" { type = string; default = "PROD-01" }

variable "vnet_address_space" { type = string; default = "10.1.0.0/16" }
variable "subnet_public_prefix" { type = string; default = "10.1.1.0/24" }
variable "subnet_private_prefix" { type = string; default = "10.1.2.0/24" }

variable "app_service_sku" {
  type    = string
  default = "P2v3"   # Premium v3 — alto desempenho + deployment slots
}

variable "sql_sku" {
  type    = string
  default = "S2"     # Standard S2 — adequado para produção com carga moderada
}

variable "sql_admin_username" { type = string }
variable "sql_admin_password" { type = string; sensitive = true }
variable "sql_aad_admin_login" { type = string }
variable "sql_aad_admin_object_id" { type = string }

variable "allowed_ip_ranges" {
  description = "IPs permitidos no App Service (em prod, restringir a CDN/WAF)"
  type        = map(string)
  default     = {}
}

variable "key_vault_allowed_ips" {
  description = "IPs com acesso ao Key Vault em prod (ex: IPs dos pipelines CI/CD)"
  type        = list(string)
  default     = []
}

variable "alert_emails" {
  type = list(object({ name = string; email = string }))
  default = []
}
