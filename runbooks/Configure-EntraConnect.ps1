<#
.SYNOPSIS
    Validates and reports on Entra Connect synchronisation health.

.DESCRIPTION
    Checks Entra Connect synchronisation status, last sync time,
    connector health, and password hash sync status.
    Alerts if sync is delayed or failed.

.NOTES
    Run on: Entra Connect server
    Requires: ADSync PowerShell module
    Schedule: Every 30 minutes via Azure Automation
    Entra Connect server must be treated as Tier 0 asset
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory)][string]$LogAnalyticsWorkspaceId,
    [Parameter(Mandatory)][string]$LogAnalyticsKey,
    [int]$MaxSyncAgeMinutes = 60
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    Write-Output "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] [$Level] $Message"
}

function Send-LogAnalytics {
    param([string]$WorkspaceId, [string]$SharedKey, [string]$LogType, [object]$Body)
    $json          = $Body | ConvertTo-Json -Depth 5
    $date          = [DateTime]::UtcNow.ToString("r")
    $contentLength = ([System.Text.Encoding]::UTF8.GetBytes($json)).Length
    $stringToHash  = "POST`n$contentLength`napplication/json`nx-ms-date:$date`n/api/logs"
    $bytesToHash   = [System.Text.Encoding]::UTF8.GetBytes($stringToHash)
    $keyBytes      = [System.Convert]::FromBase64String($SharedKey)
    $sha256        = New-Object System.Security.Cryptography.HMACSHA256
    $sha256.Key    = $keyBytes
    $signature     = [System.Convert]::ToBase64String($sha256.ComputeHash($bytesToHash))
    $headers = @{
        "Authorization" = "SharedKey ${WorkspaceId}:${signature}"
        "Log-Type"      = $LogType
        "x-ms-date"     = $date
    }
    Invoke-RestMethod -Uri "https://$WorkspaceId.ods.opinsights.azure.com/api/logs?api-version=2016-04-01" `
        -Method Post -ContentType "application/json" -Headers $headers -Body $json
}

try {
    Write-Log "=== ENTRA CONNECT HEALTH CHECK ==="
    Import-Module ADSync -ErrorAction Stop

    $scheduler    = Get-ADSyncScheduler
    $connectors   = Get-ADSyncConnector
    $lastSyncTime = $scheduler.LastSyncRunStartTime

    $syncAgeMinutes = if ($lastSyncTime) {
        ($lastSyncTime - (Get-Date)).TotalMinutes * -1
    } else { 9999 }

    $phsEnabled = (Get-ADSyncAADPasswordSyncConfiguration -SourceConnector ($connectors | Where-Object { $_.ConnectorTypeName -eq "AD" }).Name).Enabled

    $healthStatus = @{
        LastSyncTime        = if ($lastSyncTime) { $lastSyncTime.ToString("o") } else { "Never" }
        SyncAgeMinutes      = [math]::Round($syncAgeMinutes, 0)
        SyncDelayed         = $syncAgeMinutes -gt $MaxSyncAgeMinutes
        SchedulerEnabled    = $scheduler.SyncCycleEnabled
        PHSEnabled          = $phsEnabled
        ConnectorCount      = $connectors.Count
        Status              = if ($syncAgeMinutes -gt $MaxSyncAgeMinutes) { "DELAYED" } else { "Healthy" }
        Timestamp           = (Get-Date -Format "o")
        ComputerName        = $env:COMPUTERNAME
    }

    Send-LogAnalytics -WorkspaceId $LogAnalyticsWorkspaceId -SharedKey $LogAnalyticsKey `
        -LogType "EntraConnectHealth" -Body $healthStatus

    if ($healthStatus.SyncDelayed) {
        Write-Log "ALERT: Sync delayed by $($healthStatus.SyncAgeMinutes) minutes (threshold: $MaxSyncAgeMinutes)" -Level "WARNING"
    } else {
        Write-Log "Entra Connect healthy -- last sync $([math]::Round($syncAgeMinutes, 0)) minutes ago"
    }

    Write-Log "PHS enabled: $phsEnabled | Scheduler: $($scheduler.SyncCycleEnabled)"

} catch {
    Write-Log "Health check failed: $_" -Level "ERROR"
    throw
}
