# Architecture Notes -- Zero Trust Hybrid Workload

## Entra Connect Configuration

Sync topology: Single Entra Connect server (staging mode standby recommended for production)
- Sync scope: All OUs except Service Accounts and legacy computer OUs
- Password Hash Sync: enabled -- sync interval 2 minutes
- Seamless SSO: enabled -- transparent auth for domain-joined devices
- Device writeback: enabled -- required for Hybrid AAD Join CA policy

Entra Connect server requirements:
- Windows Server 2019 or 2022
- Domain-joined but NOT on domain controllers
- Treat as Tier 0 asset -- same security posture as domain controllers
- No other workloads on this server
- Outbound HTTPS (443) to Azure required

Staging mode standby:
- Second Entra Connect server in staging mode -- receives sync but does not export
- If primary fails: open Entra Connect wizard on standby, disable staging mode
- Promotion takes < 5 minutes -- synchronisation resumes immediately

## Network Design

VNet: vnet-zero-trust, 10.10.0.0/16

Subnet allocation:
- AzureBastionSubnet: 10.10.0.0/26 (required name, /26 minimum)
- WebSubnet: 10.10.1.0/24 (presentation tier)
- AppSubnet: 10.10.2.0/24 (application tier)
- DBSubnet: 10.10.3.0/24 (data tier -- most restrictive)
- ManagementSubnet: 10.10.4.0/24 (admin infrastructure)

Traffic flow rules:
- Internet -> Application Gateway -> WebSubnet (port 80/443)
- WebSubnet -> AppSubnet (port 80/443/8080)
- AppSubnet -> DBSubnet (port 1433/5432/3306)
- DBSubnet -> No outbound (deny all)
- BastionSubnet -> Any subnet (RDP 3389, SSH 22)
- All VMs: no public IP -- Bastion is the only admin path

## Hybrid AAD Join Configuration

1. Verify SCP in Active Directory:
   Get-ADObject "CN=62a0ff2e-97b9-4513-943f-0d221bd30080,CN=Device Registration Configuration,CN=Services,CN=Configuration,DC=corp,DC=local"

2. Enable device writeback in Entra Connect:
   - Run Entra Connect wizard > Configure device options > Configure Hybrid Azure AD join

3. Verify devices are registering:
   Azure portal > Entra ID > Devices > filter by Join Type = Hybrid Azure AD joined

4. Configure Conditional Access device compliance policy:
   - Target: Azure portal + management console apps
   - Grant: Require hybrid AAD joined OR compliant device

## MDI Sensor Deployment

Deploy MDI sensor on ALL domain controllers:
1. Download sensor from: security.microsoft.com > Settings > Identities
2. Install on each DC: MSI installer, provide Access Key from MDI portal
3. Verify sensor status: MDI portal > Settings > Sensors > all should show Running
4. Enable auditing: GPO to enable advanced AD DS auditing (object access, account management)

Sensor requirements:
- .NET Framework 4.7 or later
- 2 cores, 6 GB RAM minimum per DC (sensor + DC workload)
- Outbound HTTPS (443) to MDI endpoint

## Azure Bastion Configuration

SKU: Standard (required for tunneling and IP connect features)
- Copy/paste: enabled
- File copy: enabled (for legitimate file transfers via Bastion)
- Tunneling: enabled (native client RDP/SSH via Azure CLI)
- Shareable link: disabled (security -- no unauthenticated link sharing)

Bastion + JIT complementary model:
- Bastion: browser-based RDP/SSH without public IP on VMs
- JIT: governs which source IPs can reach VMs via Bastion for direct port access
- Use Bastion for browser sessions + JIT for native client tunneling
