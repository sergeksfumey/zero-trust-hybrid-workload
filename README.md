# Zero Trust Hybrid Workload Architecture

[![Case Study](https://img.shields.io/badge/Live%20Case%20Study-sergeksfumey.com-0A66C2?style=flat&logo=google-chrome&logoColor=white)](https://sergeksfumey.com/projects/azure-native-segmentation)
[![Architecture](https://img.shields.io/badge/Architecture-Zero%20Trust%20Hybrid-7B2D8B?style=flat)]()
[![Framework](https://img.shields.io/badge/Framework-NIST%20SP%20800--207-red?style=flat)]()
[![Compliance](https://img.shields.io/badge/Compliance-CIS%20Controls%20v8-green?style=flat)]()

> **Design Study** -- Independent architecture exercise for hybrid enterprise environments. Not associated with a production deployment.

Identity-first Zero Trust security for hybrid environments -- private-only workload exposure, three-tier NSG segmentation, Azure Bastion exclusive admin access, Entra Connect hybrid identity, and unified Sentinel SIEM across on-premises AD and Azure.

---

## Architecture Diagram

```mermaid
flowchart TD
    subgraph OnPrem["On-Premises"]
        AD["Active Directory DS\ncorp domain"]
        MDI["Defender for Identity\nDC sensor\nPass-the-Hash detection"]
    end

    subgraph HybridIdentity["Hybrid Identity Control Plane"]
        EntraConnect["Entra Connect\nPHS + Seamless SSO\nGroup sync"]
        EntraID["Microsoft Entra ID\nUnified identity plane"]
        CA["Conditional Access\nMFA · Legacy block\nDevice compliance · Risk"]
    end

    subgraph Network["Three-Tier Network (Private-Only)"]
        Bastion["Azure Bastion\nBrowser RDP/SSH\nNo public IP on VMs"]
        WebSubnet["WebSubnet\nPresentation tier\nApp Gateway inbound only"]
        AppSubnet["AppSubnet\nApplication tier\nWebSubnet inbound only"]
        DBSubnet["DBSubnet\nData tier\nAppSubnet only · Deny all outbound"]
    end

    subgraph Workload["Workload Protection"]
        DfC["Defender for Cloud\nJIT VM Access\nSecure Score"]
    end

    subgraph Monitoring["Unified Hybrid Monitoring"]
        LA["Log Analytics Workspace"]
        Sentinel["Microsoft Sentinel\nHybrid SIEM\nOn-prem + cloud correlation"]
    end

    AD -->|PHS sync| EntraConnect
    EntraConnect --> EntraID
    EntraID --> CA
    CA -->|Enforces| Network
    MDI -->|Identity alerts| Sentinel
    Bastion --> WebSubnet
    Bastion --> AppSubnet
    Bastion --> DBSubnet
    WebSubnet --> AppSubnet
    AppSubnet --> DBSubnet
    DfC --> DBSubnet
    DfC --> AppSubnet
    CA --> LA
    EntraID --> LA
    Bastion --> LA
    DfC --> LA
    MDI --> LA
    LA --> Sentinel
```

---

## Executive Summary

Architected a Zero Trust hybrid security architecture for enterprise environments integrating on-premises Active Directory with Azure cloud workloads -- establishing identity-first access governance, private-only workload exposure, three-tier network segmentation, JIT administrative access through Azure Bastion, and centralised threat monitoring through Microsoft Sentinel.

Unlike purely cloud-native Zero Trust models, this architecture is designed for the operational reality of organisations with existing on-premises AD investments -- extending Zero Trust consistently across both identity domains without requiring full cloud migration.

---

## Architecture Principles

- Never trust, always verify -- no implicit trust based on network location or domain membership
- Identity as the primary security perimeter -- decisions based on verified identity, device state, and contextual risk
- Private-only workload exposure -- public IP addresses eliminated from all workload and management surfaces
- Segmentation by design -- web, application, and database tiers architecturally isolated
- Least-privilege operational access -- RBAC and JIT across all administrative functions
- Secure-by-default admin access -- Azure Bastion as the exclusive administrative path
- Continuous monitoring across both identity domains -- on-premises and cloud unified in Sentinel
- Compliance by design -- controls mapped to NIST and CIS from initial architecture phase

---

## Architecture Layers

### 1. Hybrid Identity Control Plane

Entra Connect synchronisation configuration:

| Component | Configuration | Purpose |
|---|---|---|
| Password Hash Synchronisation | Enabled | Cloud auth without on-premises dependency |
| UPN Synchronisation | Matched to routable domain | Consistent user identity across domains |
| Group Synchronisation | Selective group sync | Cloud RBAC from on-premises groups |
| Device Writeback | Enabled | Hybrid Azure AD join for CA device compliance |
| Seamless SSO | Enabled | Transparent auth for domain-joined devices |

PHS selected over PTA: cloud authentication resilient to on-premises outages -- critical for environments where on-premises availability cannot be guaranteed during incidents.

Conditional Access policies:

| Policy | Conditions | Grant Controls |
|---|---|---|
| Require MFA -- All Hybrid Users | All cloud apps, all hybrid identities | Require MFA |
| Block Legacy Authentication | Legacy auth protocols (NTLM, Basic Auth) | Block access |
| Require Compliant or Hybrid-Joined Device | Azure portal and management resources | Hybrid AAD joined or Intune compliant |
| Location-Based Restriction | Outside trusted named locations | MFA + compliant device |
| Risk-Based Access Response | Identity Protection: Medium or High risk | MFA + password change |

Hybrid Azure AD join: enables on-premises domain-joined devices to satisfy CA device requirements without full Intune migration -- critical accommodation for existing device fleets.

### 2. Network Segmentation Control Plane

Private-only exposure: all workloads deployed without public IP addresses. External access mediated through Application Gateway or Front Door. No direct internet-accessible management or application endpoints.

Three-tier subnet architecture:

| Subnet | Tier | Permitted Inbound | Permitted Outbound |
|---|---|---|---|
| WebSubnet | Presentation | App Gateway / Front Door only | AppSubnet only |
| AppSubnet | Application | WebSubnet only | DBSubnet + Azure services |
| DBSubnet | Data | AppSubnet only | Deny all outbound |
| BastionSubnet | Admin access | Azure Bastion service tags only | VNet RDP/SSH to targets |
| ManagementSubnet | Management infra | BastionSubnet only | Restricted |

NSG design principles:
- Default deny-all inbound and outbound on all subnets
- Inter-tier communication restricted to minimum required ports
- Database tier: no direct access from web tier, application tier only
- NSG flow logs enabled on all subnets for visibility and forensics

### 3. Workload Access and Protection Layer

Azure Bastion -- exclusive administrative path:
- Browser-based RDP and SSH over TLS -- no public IP on target VMs
- Entra ID authentication before Bastion session established
- Session logging: user identity, target VM, duration, activity
- Replaces traditional jumpbox VM -- no OS patching, no public IP, no availability management

JIT VM Access via Defender for Cloud:
- RDP (3389) and SSH (22) blocked by default
- Request: source IP specification + defined access duration required
- Approved: port opened for requesting source IP only, for approved duration
- Automatic closure after expiry -- no manual cleanup
- Full audit trail: request, approval, access, closure

RBAC least-privilege:
- Assignments scoped to minimum required resource scope
- No permanent Owner/Contributor at subscription scope
- PIM eligible roles for time-bound privileged activation
- Regular access reviews via Entra ID Identity Governance

### 4. Monitoring and Detection Layer

Hybrid telemetry sources:

| Source | Telemetry | Collection Method |
|---|---|---|
| On-premises AD | Authentication events, privileged operations | Defender for Identity sensor |
| Entra Connect | Sync health, hybrid auth events | Entra Connect Health |
| Microsoft Entra ID | Sign-in logs, audit logs, risky users | Diagnostic settings to Log Analytics |
| Azure VMs | OS events, authentication, process activity | Azure Monitor Agent |
| NSG Flow Logs | Traffic patterns, denied connections | NSG diagnostics to Log Analytics |
| Azure Bastion | Admin session logs | Bastion diagnostics to Log Analytics |
| Defender for Cloud | Workload alerts, recommendations | Defender to Log Analytics |

Defender for Identity on-premises coverage:
- Pass-the-Hash and Pass-the-Ticket detection
- Kerberoasting and AS-REP Roasting patterns
- Privilege escalation via sensitive group membership changes
- Lateral movement indicators across on-premises AD
- DC shadow attacks and suspicious replication requests

Sentinel hybrid-specific detections:
- On-premises compromise pivoting to cloud (same identity, on-prem then Entra sign-in)
- Hybrid identity sync abuse (suspicious Entra Connect changes)
- Lateral movement across hybrid boundary (on-prem indicators + cloud access)
- Privileged identity escalation (on-prem group change + elevated cloud activity)

---

## Design Decisions

### ADR-001 -- PHS over Pass-Through Authentication
**Decision:** Password Hash Synchronisation as hybrid auth method
**Rationale:** PTA routes cloud auth to on-premises DCs -- fails if on-premises connectivity disrupted. PHS enables cloud auth independently of on-premises availability -- critical for business continuity during incidents.
**Trade-off:** Hash derivative of on-premises passwords stored in Entra ID. Entra Connect server must be treated as Tier 0 asset.

### ADR-002 -- Azure Bastion over Traditional Jumpbox VMs
**Decision:** Bastion as exclusive admin access path -- no jumpbox VMs
**Rationale:** Jumpbox VMs require public IP exposure, OS patching, security hardening, and availability management. Bastion eliminates all as a Microsoft-managed PaaS service.
**Trade-off:** Hourly availability charge plus per-session data costs. Justified by elimination of jumpbox overhead and public IP exposure.

### ADR-003 -- Three-Tier Segmentation over Flat VNet
**Decision:** Architecturally enforced web/app/data tier isolation via NSGs
**Rationale:** Flat VNet allows direct lateral movement from any compromised workload to database. Three-tier segmentation contains blast radius -- web compromise cannot reach DB without traversing app tier, significantly increasing attack complexity and detectability.
**Trade-off:** NSG rule complexity at scale. Mitigated through Terraform IaC and Azure Policy enforcement.

### ADR-004 -- Hybrid Azure AD Join for Device Compliance
**Decision:** Hybrid AAD join satisfying CA device requirements -- no full Intune migration
**Rationale:** Full Intune enrollment is disruptive for large existing on-premises device fleets. Hybrid AAD join enables device-based CA enforcement immediately across existing domain-joined Windows devices.
**Trade-off:** Lower device management visibility than full Intune. Acceptable for organisations with existing on-premises MDM maturity.

### ADR-005 -- MDI for On-Premises SIEM Coverage
**Decision:** Defender for Identity sensors on on-premises DCs feeding Sentinel
**Rationale:** Sentinel without MDI has no visibility into on-premises AD authentication -- the most common hybrid attack entry point. MDI closes this hybrid visibility gap.
**Trade-off:** Per-user licensing cost. Essential for any hybrid Sentinel deployment.

### ADR-006 -- Private-Only Exposure as Default Principle
**Decision:** No public IP addresses on any workload or management surface
**Rationale:** Public IPs create attack surface reachable before authentication controls are evaluated. Eliminating as a default principle removes this consistently -- not as per-workload decisions that create governance gaps.
**Trade-off:** Requires Application Gateway or Front Door for external-facing services.

---

## Technologies

| Category | Technologies |
|---|---|
| Hybrid Identity | Microsoft Entra ID · Entra Connect · PHS · Seamless SSO |
| Identity Governance | Conditional Access · Identity Protection · Azure RBAC · PIM |
| Network Segmentation | Azure VNet · NSGs · Three-Tier Subnet Architecture |
| Secure Admin Access | Azure Bastion · JIT VM Access |
| Workload Protection | Microsoft Defender for Cloud · Azure RBAC |
| On-Premises Identity | Microsoft Defender for Identity |
| Monitoring and SIEM | Microsoft Sentinel · Log Analytics · Azure Monitor |
| Compliance | NIST SP 800-207 · CIS Controls v8 |

---

## Compliance Mapping

| Control | Framework | Implementation |
|---|---|---|
| Identity verification | NIST 800-207 Tenant 1 | CA -- verify every request explicitly |
| Least privilege | NIST 800-207 Tenant 2 | PIM JIT · RBAC scoping |
| Assume breach | NIST 800-207 Tenant 3 | Sentinel · MDI · JIT VM Access |
| Identity governance | CIS Control 5 | CA policies · Entra Connect sync |
| Access control | CIS Control 6 | RBAC · PIM · Hybrid AAD join |
| Audit logging | CIS Control 8 | Log Analytics -- all sources |
| Network segmentation | CIS Control 12 | Three-tier NSG architecture |
| Secure access | PR.AC-3 (NIST CSF) | Azure Bastion exclusive admin path |
| Continuous monitoring | DE.CM-1 (NIST CSF) | Sentinel -- hybrid SIEM |

---

## Repository Structure
```
zero-trust-hybrid-workload/
├── terraform/
│   ├── modules/
│   │   ├── hybrid-networking/
│   │   ├── azure-bastion/
│   │   └── monitoring/
│   └── environments/
│       └── prod/
├── runbooks/
│   ├── Configure-EntraConnect.ps1
│   ├── Enable-HybridAADJoin.ps1
│   └── Get-HybridSecurityReport.ps1
├── kql/
│   ├── hybrid-pivot-detection.kql
│   ├── bastion-session-audit.kql
│   └── entra-connect-health.kql
├── docs/
│   ├── architecture.md
│   ├── compliance-mapping.md
│   └── hybrid-identity-guide.md
└── pipelines/
    └── azure-pipelines.yml
```
---

## Future Evolution

- Entra Application Proxy extending CA governance to on-premises legacy apps without public exposure
- Azure Virtual WAN for scalable hybrid connectivity across multiple sites and regions
- Network Manager for centralised NSG policy management at scale
- UEBA integration for advanced risk-based CA automation
- Cross-cloud Zero Trust extension to AWS and GCP via Entra ID federation
- Continuous compliance drift detection via Azure Policy and Defender regulatory compliance

---

*Part of the [sergeksfumey](https://github.com/sergeksfumey) infrastructure architecture portfolio · [sergeksfumey.com](https://sergeksfumey.com)*
