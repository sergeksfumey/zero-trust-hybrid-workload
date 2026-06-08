# Hybrid Identity Configuration Guide

## Entra Connect Deployment Checklist

Pre-installation:
- [ ] Windows Server 2019/2022, not a domain controller
- [ ] .NET Framework 4.7.2 or later installed
- [ ] SQL Server 2019 LocalDB (bundled) or SQL Server for large environments
- [ ] Outbound HTTPS (443) to Azure confirmed
- [ ] Entra ID Global Administrator credentials available
- [ ] On-premises Enterprise Admin credentials available

Installation:
1. Download Entra Connect from Microsoft Download Center
2. Run AzureADConnect.msi as Administrator
3. Select: Use express settings (for single forest) or Customize
4. If customizing: select Password Hash Synchronisation + Seamless SSO
5. Enable: Device writeback (required for Hybrid AAD Join)
6. Configure: Filtered sync if not all OUs should sync
7. Complete installation and verify initial sync

Post-installation verification:
- Check sync status: Synchronization Service Manager
- Verify PHS: Get-ADSyncAADPasswordSyncConfiguration
- Check Seamless SSO: Get-AzureADSSOStatus (via Azure AD PowerShell)
- Confirm sync in Entra portal: Entra ID > Users -- should see on-prem users

## Conditional Access Deployment Order

Phase 1 -- Report-only (Weeks 1-4):
1. Require MFA -- All Users (report-only)
2. Block Legacy Authentication (report-only)
Review sign-in logs daily -- identify false positives and service accounts

Phase 2 -- Enforce low-risk policies (Weeks 5-6):
3. Enable Block Legacy Authentication
Review for 2 weeks -- ensure no legitimate legacy auth broken

Phase 3 -- Enforce MFA (Week 7+):
4. Enable Require MFA -- All Users
5. Add: Require Compliant or Hybrid-Joined Device for admin access
6. Add: Location-based restriction for outside named locations
7. Add: Risk-based response for medium/high risk sign-ins

## Hybrid AAD Join Verification

On a domain-joined workstation:
Run: dsregcmd /status

Expected output:
    AzureAdJoined: YES
    DomainJoined: YES
    AzureAdPrt: YES (SSO token present)

If AzureAdJoined = NO:
1. Verify SCP configuration in AD
2. Check Entra Connect device writeback is enabled
3. Verify device is in an OU that is in Entra Connect sync scope
4. Force sync: Start-ADSyncSyncCycle -PolicyType Delta
5. Wait 15 minutes, then re-run dsregcmd /status
