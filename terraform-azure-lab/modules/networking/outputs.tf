output "vnet_id" {
  description = "ID da Virtual Network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Nome da Virtual Network"
  value       = azurerm_virtual_network.main.name
}

output "subnet_public_id" {
  description = "ID da subnet pública (App Service)"
  value       = azurerm_subnet.public.id
}

output "subnet_private_id" {
  description = "ID da subnet privada (Base de Dados)"
  value       = azurerm_subnet.private.id
}

output "nsg_public_id" {
  description = "ID do NSG da subnet pública"
  value       = azurerm_network_security_group.public.id
}

output "nsg_private_id" {
  description = "ID do NSG da subnet privada"
  value       = azurerm_network_security_group.private.id
}
