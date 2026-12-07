environment   = "dev"
location      = "westeurope"
unique_suffix = "cm01"

# Placeholders: replace with real values before a real deployment.
# 203.0.113.0/24 is reserved for documentation, so it is never anyone's real address.
api_server_authorized_ip_ranges = ["203.0.113.10/32"]

# Object ID of the Entra ID group "AKS-Admins" (placeholder).
aks_admin_group_object_ids = ["00000000-0000-0000-0000-000000000000"]