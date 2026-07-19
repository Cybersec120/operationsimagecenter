variable "resource_group_name" {
  description = "Resource group for shared container services (registry + cluster)"
  type        = string
  default     = "rg-shared-containers"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "acr_name" {
  description = "Globally unique ACR name (alphanumeric only, no dashes)"
  type        = string
}

variable "aks_cluster_name" {
  description = "Name of the AKS cluster"
  type        = string
  default     = "aks-shared-prod"
}

variable "aks_node_count" {
  description = "Initial node count for the default node pool"
  type        = number
  default     = 2
}

variable "aks_node_vm_size" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "aks_min_node_count" {
  description = "Minimum nodes for autoscaling"
  type        = number
  default     = 1
}

variable "aks_max_node_count" {
  description = "Maximum nodes for autoscaling"
  type        = number
  default     = 5
}

variable "tags" {
  description = "Common resource tags"
  type        = map(string)
  default = {
    environment = "shared"
    managed_by  = "terraform"
    project     = "container-pipeline"
  }
}
