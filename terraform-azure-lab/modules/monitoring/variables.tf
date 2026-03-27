# variables.tf
variable "project" { type = string }
variable "environment" { type = string }
variable "location" { type = string; default = "West Europe" }
variable "resource_group_name" { type = string }
variable "app_service_id" { type = string }
variable "app_service_plan_id" { type = string }
variable "alert_email_receivers" {
  description = "Lista de emails para alertas"
  type = list(object({
    name  = string
    email = string
  }))
  default = []
}
variable "tags" { type = map(string); default = {} }
