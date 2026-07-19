variable "pipeline_oidc_issuer" {
  description = "OIDC issuer URL for the CI system (e.g. Azure DevOps org or GitHub repo issuer)"
  type        = string
}

variable "pipeline_oidc_subject" {
  description = "OIDC subject claim matching the specific pipeline/branch allowed to authenticate"
  type        = string
}

resource "azuread_application" "pipeline" {
  display_name = "container-pipeline-cd"
}

resource "azuread_service_principal" "pipeline" {
  client_id = azuread_application.pipeline.client_id
}

resource "azuread_application_federated_identity_credential" "pipeline" {
  application_id = azuread_application.pipeline.id
  display_name   = "container-pipeline-oidc"
  description    = "OIDC trust for CI pipeline — build/push images, deploy to AKS"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = var.pipeline_oidc_issuer
  subject        = var.pipeline_oidc_subject
}

# Push/pull rights to the registry — scoped, no admin creds
resource "azurerm_role_assignment" "pipeline_acr_push" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPush"
  principal_id         = azuread_service_principal.pipeline.object_id
}

# Deploy rights to the cluster
resource "azurerm_role_assignment" "pipeline_aks_deploy" {
  scope                = azurerm_kubernetes_cluster.aks.id
  role_definition_name = "Azure Kubernetes Service RBAC Writer"
  principal_id         = azuread_service_principal.pipeline.object_id
}
