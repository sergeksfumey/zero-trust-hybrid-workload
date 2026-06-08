# Compliance Control Mapping

## NIST SP 800-207 Zero Trust Architecture

| Tenant | Description | Implementation |
|---|---|---|
| Verify Explicitly | All resources authenticate and authorise | CA evaluates identity, device, location, risk every request |
| Least Privilege | JIT with context-aware policies | PIM JIT · RBAC scoping · JIT VM Access |
| Assume Breach | Minimise blast radius | Three-tier segmentation · Sentinel · MDI |

## CIS Controls v8

| Control | Description | Implementation |
|---|---|---|
| 5.2 | Use unique passwords | CA MFA enforcement -- no password-only auth |
| 5.3 | Disable dormant accounts | Entra ID lifecycle management · Access reviews |
| 6.3 | Require MFA for admin | CA -- MFA all hybrid users including admins |
| 6.5 | Require MFA for remote access | CA -- location-based + MFA + device compliance |
| 12.2 | Establish network infrastructure | Three-tier VNet · NSG micro-segmentation |
| 12.8 | Establish dedicated computing resources | ManagementSubnet isolation · Bastion access only |
| 13.3 | Deploy network monitoring | NSG flow logs · Bastion session logs · Sentinel |

## NIST Cybersecurity Framework

| Category | Control | Implementation |
|---|---|---|
| PR.AC-1 | Identities and credentials managed | Entra Connect · Entra ID identity governance |
| PR.AC-3 | Remote access managed | Azure Bastion · JIT VM Access |
| PR.AC-4 | Access permissions enforced | RBAC · Conditional Access policies |
| PR.AC-5 | Network integrity protected | Three-tier NSG · private-only exposure |
| PR.AC-6 | Identities authenticated | MFA · Hybrid AAD join · PIM |
| DE.CM-1 | Networks monitored | Sentinel · NSG flow logs · MDI |
| DE.CM-3 | Personnel activity monitored | Bastion audit logs · PIM audit · CA sign-in logs |
