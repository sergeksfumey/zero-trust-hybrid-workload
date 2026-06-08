# =============================================================================
# Module: azure-bastion
# Description: Azure Bastion Standard for private-only VM administrative access
# =============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

resource "azurerm_public_ip" "bastion" {
  name                = "pip-azure-bastion"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_bastion_host" "main" {
  name                = "bastion-zero-trust"
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Standard"

  copy_paste_enabled     = true
  file_copy_enabled      = true
  shareable_link_enabled = false
  tunneling_enabled      = true
  ip_connect_enabled     = true

  ip_configuration {
    name                 = "bastion-ip-config"
    subnet_id            = var.bastion_subnet_id
    public_ip_address_id = azurerm_public_ip.bastion.id
  }

  tags = var.tags
}

# Diagnostic settings -- all Bastion sessions logged
resource "azurerm_monitor_diagnostic_setting" "bastion" {
  name                       = "diag-bastion-sessions"
  target_resource_id         = azurerm_bastion_host.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log { category = "BastionAuditLogs" }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

output "bastion_id" {
  value = azurerm_bastion_host.main.id
}

output "bastion_dns_name" {
  value = azurerm_bastion_host.main.dns_name
}
