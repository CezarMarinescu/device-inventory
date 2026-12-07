variable "subscription_id" {
  description = "Azure subscription to deploy into"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "westeurope"
}

variable "environment" {
  description = "Environment name, used in resource names"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be dev, test or prod."
  }
}

variable "unique_suffix" {
  description = "Short suffix to make the registry name globally unique"
  type        = string
  default     = "cm01"
}

variable "node_count" {
  description = "Number of nodes in the system node pool"
  type        = number
  default     = 2
}

variable "node_vm_size" {
  description = "VM size of the nodes"
  type        = string
  default     = "Standard_D2s_v5"
}

variable "aks_admin_group_object_ids" {
  description = "Object IDs of the Entra ID groups whose members are cluster admins"
  type        = list(string)
}

variable "api_server_authorized_ip_ranges" {
  description = "Public IP ranges allowed to reach the cluster's API server, in CIDR form (e.g. 203.0.113.10/32)"
  type        = list(string)

  validation {
    condition     = length(var.api_server_authorized_ip_ranges) > 0
    error_message = "Give at least one IP range; an empty list would leave the API server open to the whole internet."
  }
}