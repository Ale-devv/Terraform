# =============================================================================
# MÓDULO: networking
# Cria a Virtual Network, Subnets e Network Security Groups
# =============================================================================

# ─── Virtual Network ─────────────────────────────────────────────────────────
resource "azurerm_virtual_network" "main" {
  name                = "vnet-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.vnet_address_space]

  tags = var.tags
}

# ─── Subnet Pública (App Service) ────────────────────────────────────────────
resource "azurerm_subnet" "public" {
  name                 = "snet-public-${var.environment}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_public_prefix]

  # Delegação necessária para o App Service
  delegation {
    name = "app-service-delegation"
    service_delegation {
      name = "Microsoft.Web/serverFarms"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/action"
      ]
    }
  }
}

# ─── Subnet Privada (Base de Dados) ──────────────────────────────────────────
resource "azurerm_subnet" "private" {
  name                 = "snet-private-${var.environment}"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [var.subnet_private_prefix]

  # Permite endpoints privados nesta subnet
  private_endpoint_network_policies = "Disabled"
}

# ─── NSG — Subnet Pública ─────────────────────────────────────────────────────
# Regras de firewall para a camada de aplicação
resource "azurerm_network_security_group" "public" {
  name                = "nsg-public-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Permitir HTTPS de qualquer lugar
  security_rule {
    name                       = "Allow-HTTPS-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Permitir HTTP (redireciona para HTTPS na app)
  security_rule {
    name                       = "Allow-HTTP-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  # Bloquear todo o tráfego inbound não explicitamente permitido
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = var.tags
}

# ─── NSG — Subnet Privada ────────────────────────────────────────────────────
# Apenas a subnet pública pode falar com a base de dados
resource "azurerm_network_security_group" "private" {
  name                = "nsg-private-${var.project}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  # Só permite SQL da subnet pública
  security_rule {
    name                       = "Allow-SQL-From-App"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "1433"
    source_address_prefix      = var.subnet_public_prefix
    destination_address_prefix = "*"
  }

  # Bloquear todo o resto
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = var.tags
}

# ─── Associar NSGs às Subnets ────────────────────────────────────────────────
resource "azurerm_subnet_network_security_group_association" "public" {
  subnet_id                 = azurerm_subnet.public.id
  network_security_group_id = azurerm_network_security_group.public.id
}

resource "azurerm_subnet_network_security_group_association" "private" {
  subnet_id                 = azurerm_subnet.private.id
  network_security_group_id = azurerm_network_security_group.private.id
}
