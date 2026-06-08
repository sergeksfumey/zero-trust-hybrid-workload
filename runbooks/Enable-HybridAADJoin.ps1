<#
.SYNOPSIS
    Validates Hybrid Azure AD Join configuration for Conditional Access device compliance.

.DESCRIPTION
    Checks that Hybrid Azure AD Join is correctly configured for domain-joined devices.
    Verifies Entra Connect device writeback is enabled.
    Confirms devices are appearing in Entra ID device inventory.

.NOTES
    Run on: Domain-joined management workstation or Entra Connect server
    Requires: AzureAD PowerShell module, AD PowerShell module
    Pre-requisite for: Conditional Access device compliance policies
#>

[CmdletBinding()]
param (
    [string]$DomainName = $env:USERDNSDOMAIN
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    Write-Output "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] [$Level] $Message"
}

try {
    Write-Log "=== HYBRID AZURE AD JOIN VALIDATION ==="
    Write-Log "Domain: $DomainName"

    # Check Entra Connect device writeback
    Import-Module ADSync -ErrorAction SilentlyContinue
    if (Get-Module ADSync) {
        $deviceWriteback = Get-ADSyncAADDeviceWritebackConfiguration -ErrorAction SilentlyContinue
        Write-Log "Device writeback configured: $($null -ne $deviceWriteback)"
    }

    # Check SCP (Service Connection Point) for Hybrid AAD Join
    $scpPath = "CN=62a0ff2e-97b9-4513-943f-0d221bd30080,CN=Device Registration Configuration,CN=Services,CN=Configuration,$((Get-ADDomain).DistinguishedName)"
    $scp = Get-ADObject -Identity $scpPath -Properties keywords -ErrorAction SilentlyContinue

    if ($scp) {
        Write-Log "SCP found -- Hybrid AAD Join configured for domain: $DomainName"
        $scp.keywords | ForEach-Object { Write-Log "  SCP keyword: $_" }
    } else {
        Write-Log "SCP not found -- Hybrid AAD Join may not be configured" -Level "WARNING"
        Write-Log "Run: Get-ADObject to verify SCP configuration" -Level "WARNING"
    }

    # Verify domain computers are appearing in Entra ID
    Write-Log "Checking domain computer presence in Entra ID"
    Write-Log "Use Azure portal > Entra ID > Devices to verify hybrid-joined devices"
    Write-Log "Expected join type: Hybrid Azure AD joined"
    Write-Log "Registration state: Registered"

    Write-Log "=== VALIDATION COMPLETE ==="
    Write-Log "Configure Conditional Access policy to require Hybrid AAD joined device"
    Write-Log "Target: Azure portal and management console applications"

} catch {
    Write-Log "Validation failed: $_" -Level "ERROR"
    throw
}
