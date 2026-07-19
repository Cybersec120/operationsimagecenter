resource "azurerm_kubernetes_cluster" "aks" {
  name                = var.aks_cluster_name
  resource_group_name = azurerm_resource_group.shared.name
  location            = azurerm_resource_group.shared.location
  dns_prefix          = "aksshared"

  # OIDC issuer + workload identity — pods auth to Azure with no stored secrets
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  default_node_pool {
    name                = "system"
    vm_size             = var.aks_node_vm_size
    node_count          = var.aks_node_count
    enable_auto_scaling = true
    min_count           = var.aks_min_node_count
    max_count           = var.aks_max_node_count
    os_disk_size_gb     = 64
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "azure"
    network_policy = "azure" # enforce NetworkPolicy for pod-to-pod segmentation
  }

  azure_active_directory_role_based_access_control {
    managed            = true
    azure_rbac_enabled = true # AKS auth flows through Azure RBAC/PIM, not static kubeconfig certs
  }

  oms_agent {
    log_analytics_workspace_id = azurerm_log_analytics_workspace.aks_logs.id
  }

  tags = var.tags
}

resource "azurerm_log_analytics_workspace" "aks_logs" {
  name                = "law-aks-shared"
  resource_group_name = azurerm_resource_group.shared.name
  location            = azurerm_resource_group.shared.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

# Grant AKS's kubelet identity pull access to the registry — no docker login / stored creds
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
}
