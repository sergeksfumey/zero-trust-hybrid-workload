# =============================================================================
# Environment: Production
# Description: Zero Trust Hybrid Workload Architecture
# =============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-tfstate-prod"
    storage_account_name = "stgtfstateprod001"
    container_name       = "tfstate"
    key                  = "zero-trust-hybrid/prod.tfstate"
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.tags
}

module "monitoring" {
  source              = "../../modules/monitoring"
  workspace_name      = "law-hybrid-zt-prod"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
}

module "hybrid_networking" {
  source                              = "../../modules/hybrid-networking"
  vnet_name                           = "vnet-zero-trust-prod"
  resource_group_name                 = azurerm_resource_group.main.name
  location                            = var.location
  address_space                       = ["10.10.0.0/16"]
  bastion_subnet_prefix               = ["10.10.0.0/26"]
  web_subnet_prefix                   = ["10.10.1.0/24"]
  app_subnet_prefix                   = ["10.10.2.0/24"]
  db_subnet_prefix                    = ["10.10.3.0/24"]
  management_subnet_prefix            = ["10.10.4.0/24"]
  network_watcher_name                = var.network_watcher_name
  flow_log_storage_account_id         = var.flow_log_storage_account_id
  log_analytics_workspace_id          = module.monitoring.workspace_id
  log_analytics_workspace_resource_id = module.monitoring.workspace_resource_id
  tags                                = local.tags
}

module "azure_bastion" {
  source                     = "../../modules/azure-bastion"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = var.location
  bastion_subnet_id          = module.hybrid_networking.bastion_subnet_id
  log_analytics_workspace_id = module.monitoring.workspace_id
  tags                       = local.tags
}

locals {
  tags = {
    environment = "prod"
    project     = "zero-trust-hybrid-workload"
    compliance  = "nist-800-207-cis-v8"
    owner       = "security-architecture-team"
  }
}
