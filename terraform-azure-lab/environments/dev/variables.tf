# =============================================================================
# Declaração de todas as variáveis do ambiente dev
# Os valores estão em terraform.tfvars (não commitar!) ou em variáveis de CI/CD
# =============================================================================

variable "project" {
  description = "Nome base do projecto (sem espaços, só letras e hífens)"
  type        = string
  default     = "techstore"
}

variable "environment" {
  description = "Nome do ambiente"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Região Azure"
  type        = string
  default     = "West Europe"
  # Outras opções: "North Europe", "UK South", "East US"
}

variable "owner_email" {
  description = "Email do responsável pela infraestrutura (para tags)"
  type        = string
}

variable "cost_center" {
  description = "Centro de custo (para tags e relatórios de billing)"
  type        = string
  default     = "DEV-01"
}

# ─── Rede ─────────────────────────────────────────────────────────────────────
variable "vnet_address_space" {
  type    = string
  default = "10.0.0.0/16"
}

variable "subnet_public_prefix" {
  type    = string
  default = "10.0.1.0/24"
}

variable "subnet_private_prefix" {
  type    = string
  default = "10.0.2.0/24"
}

# ─── Compute ──────────────────────────────────────────────────────────────────
variable "app_service_sku" {
  description = "SKU do App Service. Dev usa B1 (barato). Prod usa P2v3."
  type        = string
  default     = "B1"
}

# ─── Base de Dados ────────────────────────────────────────────────────────────
variable "sql_sku" {
  description = "SKU do SQL Database. Basic custa ~5€/mês. S2 custa ~75€/mês."
  type        = string
  default     = "Basic"
}

variable "sql_admin_username" {
  type    = string
  default = "sqladmindev"
}

variable "sql_admin_password" {
  description = "Password do SQL — definir em terraform.tfvars ou variável de ambiente TF_VAR_sql_admin_password"
  type        = string
  sensitive   = true
  # NÃO meter valor padrão aqui — forçar definição explícita
}

variable "sql_aad_admin_login" {
  description = "Email/nome do utilizador Azure AD que será admin do SQL"
  type        = string
}

variable "sql_aad_admin_object_id" {
  description = "Object ID do utilizador Azure AD (az ad user show --id EMAIL --query id)"
  type        = string
}

# ─── Alertas ──────────────────────────────────────────────────────────────────
variable "alert_emails" {
  description = "Quem recebe os alertas de monitorização"
  type = list(object({
    name  = string
    email = string
  }))
  default = []
}
