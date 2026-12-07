locals {
  name = "deviceinv-${var.environment}"

  tags = {
    project     = "device-inventory"
    environment = var.environment
    managed_by  = "terraform"
  }
}

data "azurerm_client_config" "current" {}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_log_analytics_workspace" "main" {
  name                         = "log-${local.name}"
  location                     = azurerm_resource_group.main.location
  resource_group_name          = azurerm_resource_group.main.name
  sku                          = "PerGB2018"
  retention_in_days            = 30
  local_authentication_enabled = false
  tags                         = local.tags
}

resource "azurerm_container_registry" "main" {
  #checkov:skip=CKV_AZURE_139:Dev - private networking needs Premium; anonymous pull and admin user are off and AKS pulls with its managed identity. Revisit for prod
  #checkov:skip=CKV_AZURE_237:Dev - dedicated data endpoints only matter together with private networking (Premium)
  #checkov:skip=CKV_AZURE_165:Dev - single region; geo-replication is availability, not security
  #checkov:skip=CKV_AZURE_233:Dev - zone redundancy is availability, not security (Premium)
  #checkov:skip=CKV_AZURE_167:Dev - cleanup of untagged images is housekeeping (Premium)
  #checkov:skip=CKV_AZURE_166:Dev - image scanning planned with Defender for Containers or in CI instead of quarantine (Premium)
  #checkov:skip=CKV_AZURE_164:N/A - rule checks trust_policy_enabled, removed in azurerm 5.0; image signing belongs in CI
  name                   = "acrdeviceinv${var.environment}${var.unique_suffix}"
  resource_group_name    = azurerm_resource_group.main.name
  location               = azurerm_resource_group.main.location
  sku                    = "Standard"
  admin_enabled          = false
  anonymous_pull_enabled = false
  tags                   = local.tags
}

resource "azurerm_kubernetes_cluster" "main" {
  #checkov:skip=CKV_AZURE_115:Dev - private cluster needs VPN or jump host; mitigated by authorized IP ranges and Entra-only login. Revisit for prod
  #checkov:skip=CKV_AZURE_117:Dev - disks encrypted at rest with platform keys; customer-managed keys only if compliance requires
  #checkov:skip=CKV_AZURE_170:Dev - uptime SLA tier is availability, not security
  #checkov:skip=CKV_AZURE_226:Dev - Standard_D2s_v5 has no local disk for ephemeral OS disks; revisit if VM size changes
  #checkov:skip=CKV_AZURE_168:N/A - Azure CNI Overlay default max pods is well above 50; capacity, not security
  #checkov:skip=CKV_AZURE_172:N/A - Key Vault secrets add-on not used; enable with rotation when Key Vault is added
  name                = "aks-${local.name}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = local.name

  default_node_pool {
    name                         = "system"
    vm_size                      = var.node_vm_size
    node_count                   = var.node_count
    only_critical_addons_enabled = true
    host_encryption_enabled      = true
    temporary_name_for_rotation  = "systemtmp"
  }

  node_provisioning_profile {
    mode = "Manual"
  }

  identity {
    type = "SystemAssigned"
  }

  local_account_disabled = true

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    tenant_id              = data.azurerm_client_config.current.tenant_id
    admin_group_object_ids = var.aks_admin_group_object_ids
  }

  api_server_access_profile {
    authorized_ip_ranges = var.api_server_authorized_ip_ranges
  }

  oidc_issuer_enabled       = true
  workload_identity_enabled = true
  azure_policy_enabled      = true

  automatic_upgrade_channel = "patch"
  node_os_upgrade_channel   = "NodeImage"

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
  }

  oms_agent {
    log_analytics_workspace_id      = azurerm_log_analytics_workspace.main.id
    msi_auth_for_monitoring_enabled = true
  }

  tags = local.tags
}

resource "azurerm_kubernetes_cluster_node_pool" "user" {
  #checkov:skip=CKV_AZURE_168:N/A - Azure CNI Overlay default max pods is well above 50; capacity, not security
  name                    = "user"
  kubernetes_cluster_id   = azurerm_kubernetes_cluster.main.id
  mode                    = "User"
  vm_size                 = var.node_vm_size
  node_count              = var.node_count
  host_encryption_enabled = true
  tags                    = local.tags
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                            = azurerm_container_registry.main.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}