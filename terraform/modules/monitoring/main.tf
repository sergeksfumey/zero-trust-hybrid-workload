# =============================================================================
# Module: monitoring
# Description: Log Analytics and Sentinel for unified hybrid SIEM
# =============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = var.workspace_name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "PerGB2018"
  retention_in_days   = 90
  tags                = var.tags
}

resource "azurerm_sentinel_log_analytics_workspace_onboarding" "main" {
  workspace_id = azurerm_log_analytics_workspace.main.id
}

# Entra ID connector
resource "azurerm_sentinel_data_connector_azure_active_directory" "entra_id" {
  name                       = "EntraID"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
}

# Defender for Cloud connector
resource "azurerm_sentinel_data_connector_microsoft_defender_advanced_threat_protection" "mde" {
  name                       = "DefenderForCloud"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
}

# Sentinel analytics rule -- On-premises to cloud pivot detection
resource "azurerm_sentinel_alert_rule_scheduled" "hybrid_pivot" {
  name                       = "rule-onprem-to-cloud-pivot"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  display_name               = "On-Premises Credential Compromise Pivoting to Cloud"
  severity                   = "High"
  enabled                    = true

  query = <<-KQL
    let MDIAlerts = SecurityAlert
        | where TimeGenerated > ago(1h)
        | where ProductName == "Azure Advanced Threat Protection"
        | where AlertSeverity in ("High", "Medium")
        | extend CompromisedUser = tostring(Entities[0].Name)
        | project MDIAlertTime = TimeGenerated, CompromisedUser, AlertName;

    let CloudSignIns = SigninLogs
        | where TimeGenerated > ago(2h)
        | where ResultType == "0"
        | project SignInTime = TimeGenerated, UserPrincipalName, IPAddress, AppDisplayName;

    MDIAlerts
    | join kind=inner CloudSignIns on $left.CompromisedUser == $right.UserPrincipalName
    | where SignInTime > MDIAlertTime
    | project MDIAlertTime, SignInTime, CompromisedUser, AlertName, IPAddress, AppDisplayName
    | extend TimeDelta = datetime_diff("minute", SignInTime, MDIAlertTime)
    | where TimeDelta < 60
  KQL

  query_frequency   = "PT1H"
  query_period      = "PT2H"
  trigger_operator  = "GreaterThan"
  trigger_threshold = 0
  tactics           = ["LateralMovement", "InitialAccess"]
  techniques        = ["T1078", "T1550"]

  incident_configuration {
    create_incident = true
    grouping {
      enabled                 = true
      lookback_duration       = "PT5H"
      reopen_closed_incidents = false
      entity_matching_method  = "Selected"
      group_by_entities       = ["Account"]
    }
  }
}

# Sentinel analytics rule -- Entra Connect sync anomaly
resource "azurerm_sentinel_alert_rule_scheduled" "entra_connect_anomaly" {
  name                       = "rule-entra-connect-sync-anomaly"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  display_name               = "Suspicious Entra Connect Synchronisation Activity"
  severity                   = "High"
  enabled                    = true

  query = <<-KQL
    AuditLogs
    | where TimeGenerated > ago(1h)
    | where Category == "DirectoryManagement"
    | where InitiatedBy.app.displayName contains "Microsoft Azure AD Connect"
    | where OperationName in (
        "Set DirSyncEnabled",
        "Update domain",
        "Add unverified domain to company",
        "Set federation settings on domain"
      )
    | project TimeGenerated, OperationName, Result,
              InitiatedBy = tostring(InitiatedBy.app.displayName),
              TargetResource = tostring(TargetResources[0].displayName)
  KQL

  query_frequency   = "PT1H"
  query_period      = "PT1H"
  trigger_operator  = "GreaterThan"
  trigger_threshold = 0
  tactics           = ["Persistence", "DefenseEvasion"]
  techniques        = ["T1098"]

  incident_configuration {
    create_incident = true
    grouping {
      enabled                 = true
      lookback_duration       = "PT5H"
      reopen_closed_incidents = false
      entity_matching_method  = "AllEntities"
    }
  }
}

output "workspace_id" {
  value = azurerm_log_analytics_workspace.main.id
}

output "workspace_resource_id" {
  value = azurerm_log_analytics_workspace.main.id
}

output "primary_shared_key" {
  value     = azurerm_log_analytics_workspace.main.primary_shared_key
  sensitive = true
}
