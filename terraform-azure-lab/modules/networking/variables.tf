variable "project" {
  description = "Nome do projecto (usado em todos os nomes de recursos)"
  type        = string
}

variable "environment" {
  description = "Ambiente (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "O ambiente deve ser: dev, staging ou prod."
  }
}

variable "location" {
  description = "Região Azure onde os recursos serão criados"
  type        = string
  default     = "West Europe"
}

variable "resource_group_name" {
  description = "Nome do Resource Group onde criar os recursos de rede"
  type        = string
}

variable "vnet_address_space" {
  description = "Espaço de endereçamento da VNet (CIDR)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_public_prefix" {
  description = "CIDR da subnet pública (App Service)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "subnet_private_prefix" {
  description = "CIDR da subnet privada (Base de Dados)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "tags" {
  description = "Tags a aplicar em todos os recursos"
  type        = map(string)
  default     = {}
}
