resource "azurerm_resource_group" "shared" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

resource "azurerm_container_registry" "acr" {
  name                = var.acr_name
  resource_group_name = azurerm_resource_group.shared.name
  location            = azurerm_resource_group.shared.location
  sku                 = "Premium" # required for content trust, private endpoints, geo-replication
  admin_enabled       = false     # OIDC/RBAC only — no admin credentials
  tags                = var.tags
}

