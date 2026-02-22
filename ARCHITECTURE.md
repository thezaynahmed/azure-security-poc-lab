# Azure Security POC Lab - Architecture Overview

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                       Azure Subscription                                 │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │              Canada Central (canadacentral)                       │  │
│  │                                                                   │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │  VNet: 192.168.0.0/16                                       │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌──────────────────────────────────────────────────────┐  │ │  │
│  │  │  │  Azure Bastion Subnet (192.168.0.128/27)            │  │ │  │
│  │  │  │  ┌────────────────┐                                  │  │ │  │
│  │  │  │  │ Azure Bastion  │  ← Secure RDP/SSH Access        │  │ │  │
│  │  │  │  └────────────────┘                                  │  │ │  │
│  │  │  └──────────────────────────────────────────────────────┘  │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌──────────────────────────────────────────────────────┐  │ │  │
│  │  │  │  Domain Controller Subnet (192.168.0.0/27)          │  │ │  │
│  │  │  │  ┌──────────┐  ┌──────────┐                         │  │ │  │
│  │  │  │  │  DC-001  │  │  DC-002  │  ← Windows Server 2022  │  │ │  │
│  │  │  │  │ (D2s_v3) │  │ (D2s_v3) │                         │  │ │  │
│  │  │  │  └──────────┘  └──────────┘                         │  │ │  │
│  │  │  └──────────────────────────────────────────────────────┘  │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌──────────────────────────────────────────────────────┐  │ │  │
│  │  │  │  Member Server Subnet (192.168.0.32/27)             │  │ │  │
│  │  │  │  ┌──────────┐  ┌──────────┐                         │  │ │  │
│  │  │  │  │ MBR-001  │  │ MBR-002  │  ← Windows Server 2022  │  │ │  │
│  │  │  │  │ (B2ms)   │  │ (B2ms)   │                         │  │ │  │
│  │  │  │  └──────────┘  └──────────┘                         │  │ │  │
│  │  │  └──────────────────────────────────────────────────────┘  │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌──────────────────────────────────────────────────────┐  │ │  │
│  │  │  │  Client Subnet (192.168.0.64/27)                    │  │ │  │
│  │  │  │  ┌──────────┐  ┌──────────┐                         │  │ │  │
│  │  │  │  │ WKS-001  │  │ WKS-002  │  ← Windows 11 23H2      │  │ │  │
│  │  │  │  │ (B2ms)   │  │ (B2ms)   │                         │  │ │  │
│  │  │  │  └──────────┘  └──────────┘                         │  │ │  │
│  │  │  └──────────────────────────────────────────────────────┘  │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌──────────────────────────────────────────────────────┐  │ │  │
│  │  │  │  Kali Subnet (192.168.0.96/27)                      │  │ │  │
│  │  │  │  ┌──────────┐                                        │  │ │  │
│  │  │  │  │ KALI-001 │  ← Kali Linux 2024.2 (Attack Box)    │  │ │  │
│  │  │  │  │ (D2s_v3) │                                        │  │ │  │
│  │  │  │  └──────────┘                                        │  │ │  │
│  │  │  └──────────────────────────────────────────────────────┘  │ │  │
│  │  │                                                             │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  │                                                                   │  │
│  │  ┌─────────────────────────────────────────────────────────────┐ │  │
│  │  │  Monitoring & Security Resource Group                      │ │  │
│  │  │                                                             │ │  │
│  │  │  ┌───────────────┐  ┌───────────────┐  ┌──────────────┐   │ │  │
│  │  │  │ Log Analytics │  │ Log Analytics │  │  Key Vault   │   │ │  │
│  │  │  │ DC Workspace  │  │ Shared WS     │  │  (Secrets)   │   │ │  │
│  │  │  │ + Sentinel    │  │ + Sentinel    │  └──────────────┘   │ │  │
│  │  │  └───────────────┘  └───────────────┘                      │ │  │
│  │  │         ▲                   ▲                               │ │  │
│  │  │         │                   │                               │ │  │
│  │  │         └───────────────────┘                               │ │  │
│  │  │              Monitoring Data Flow                           │ │  │
│  │  └─────────────────────────────────────────────────────────────┘ │  │
│  └───────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────┘
```

## Resource Naming Convention

**Pattern**: `[Abbreviation]-[Org]-[Workload]-[Env]-cace-[Instance]`

**Example**: `vm-contoso-dc-poc-cace-001`

### CAF Resource Abbreviations Used

| Resource Type | Abbreviation | Example |
|--------------|--------------|---------|
| Resource Group | rg | rg-contoso-vnet-bastion-poc-cace-001 |
| Virtual Network | vnet | vnet-contoso-poc-cace-001 |
| Subnet | snet | snet-dc |
| Network Security Group | nsg | nsg-contoso-dc-poc-cace-001 |
| Virtual Machine | vm | vm-contoso-dc-poc-cace-001 |
| Network Interface | nic | nic-vm-contoso-dc-poc-cace-001 |
| OS Disk | osdisk | osdisk-vm-contoso-dc-poc-cace-001 |
| Public IP Address | pip | pip-bastion-contoso-poc-cace-001 |
| Azure Bastion | bas | bas-contoso-poc-cace-001 |
| Log Analytics Workspace | lgw | lgw-contoso-dc-poc-cace-001 |
| Key Vault | kv | kv-contoso-poc-cace001 |

## Network Security Architecture

### Zero-Trust Design Principles

1. **Default Deny**: All NSGs have `DenyAllInbound` at priority 1000
2. **Explicit Allow**: Only necessary traffic is permitted (priority < 1000)
3. **Secure Access**: All remote access via Azure Bastion only
4. **Segmentation**: Each workload type in dedicated subnet with dedicated NSG

### NSG Rule Summary

#### Domain Controller NSG
- **RDP from Bastion** (Priority 100)
- **DNS** from VNet (Priority 200)
- **Kerberos** from VNet (Priority 210)
- **RPC Endpoint Mapper** from VNet (Priority 220)
- **LDAP** from VNet (Priority 230)
- **SMB** from VNet (Priority 240)
- **LDAPS** from VNet (Priority 250)
- **Global Catalog** from VNet (Priority 260)
- **Global Catalog SSL** from VNet (Priority 270)
- **Dynamic RPC** (49152-65535) from VNet (Priority 280)
- **Deny All** (Priority 1000)

#### Member Server NSG
- **RDP from Bastion** (Priority 100)
- **WinRM** from VNet (Priority 200)
- **HTTP/HTTPS** from VNet (Priority 300)
- **Deny All** (Priority 1000)

#### Client Workstation NSG
- **RDP from Bastion** (Priority 100)
- **Deny All** (Priority 1000)

#### Kali Linux NSG
- **SSH from Bastion** (Priority 100)
- **Deny All** (Priority 1000)

#### Azure Bastion NSG
**Inbound**:
- HTTPS from Internet (443) - Priority 100
- Gateway Manager (443) - Priority 110
- Azure Load Balancer (443) - Priority 120
- Bastion Host Communication (8080, 5701) - Priority 130
- Deny All - Priority 1000

**Outbound**:
- RDP/SSH to VNet (3389, 22) - Priority 100
- Azure Cloud (443) - Priority 110
- Bastion Host Communication (8080, 5701) - Priority 120
- Session Validation (80) - Priority 130

## Monitoring & SIEM Architecture

### Log Analytics Workspace Strategy

**Two-Workspace Approach**:

1. **lgw-[org]-dc-poc-cace-001**:
   - Dedicated to Domain Controllers
   - Isolated for compliance and security auditing
   - Sentinel enabled for AD-specific threat detection

2. **lgw-[org]-shared-poc-cace-001**:
   - Shared by Member Servers, Workstations, Kali
   - Consolidated view of application and endpoint activity
   - Sentinel enabled for comprehensive threat hunting

### Azure Monitor Agent Configuration

All VMs automatically receive:
- **Azure Monitor Agent**: Collects logs and metrics
- **Dependency Agent**: Maps network dependencies for VM Insights

### Sentinel Use Cases

1. **Active Directory Monitoring**:
   - Failed authentication attempts
   - Privileged account usage
   - DC replication issues
   - Suspicious LDAP queries

2. **Endpoint Security**:
   - Process execution anomalies
   - PowerShell script execution
   - Lateral movement detection
   - File integrity monitoring

3. **Network Security**:
   - Port scanning detection (from Kali)
   - Unusual outbound connections
   - Internal reconnaissance
   - Brute-force attempts

## Identity & Access Management

### Key Vault Integration

**Purpose**: Centralized secret management for all VMs

**Secrets Stored**:
- `adminUsername`: tbdadmin (plaintext)
- `adminPassword`: (secure string)

**Access Pattern**:
- Bicep deployment retrieves secrets during deployment
- VMs provisioned with credentials from Key Vault
- No credentials stored in code or parameter files

### Active Directory Design

**Recommended Configuration**:
- **Forest**: `lab.local`
- **Domain**: `lab.local`
- **NetBIOS**: `LAB`
- **Functional Level**: Windows Server 2016 or higher
- **DNS**: Hosted on both Domain Controllers

**OU Structure** (Suggested):
```
lab.local
├── Domain Controllers
├── Servers
│   └── Members
├── Workstations
│   └── Windows11
└── Security
    └── Kali
```

## Security Lab Scenarios

### 1. Active Directory Security Testing

**Objective**: Test AD authentication and authorization mechanisms

**Tools**: Kali Linux with BloodHound, Impacket, Responder

**Scenarios**:
- Kerberoasting attacks
- LLMNR/NBT-NS poisoning
- SMB relay attacks
- Pass-the-hash techniques
- Privilege escalation paths

### 2. Network Segmentation Validation

**Objective**: Verify NSG rules enforce proper segmentation

**Tools**: Nmap, Netcat, PowerShell

**Scenarios**:
- Port scanning from Kali to all subnets
- Attempt direct VM-to-VM communication
- Test lateral movement paths
- Validate Bastion-only access

### 3. SIEM Detection & Response

**Objective**: Generate security events and detect in Sentinel

**Tools**: Sentinel Analytics Rules, Workbooks, Playbooks

**Scenarios**:
- Failed authentication storms
- Brute-force RDP attempts
- Suspicious PowerShell execution
- Unusual process creation
- Network scanning alerts

### 4. Credential Theft Simulation

**Objective**: Simulate credential theft and detection

**Tools**: Mimikatz, CrackMapExec, Impacket

**Scenarios**:
- Dump credentials from memory
- Extract NTLM hashes
- Golden ticket attacks
- Silver ticket attacks

### 5. Lateral Movement Techniques

**Objective**: Test lateral movement detection

**Tools**: PSExec, WinRM, RDP, SMB

**Scenarios**:
- Service account abuse
- Admin share access
- Remote service creation
- Scheduled task creation

## Compliance & Governance

### Tags Applied

All resources are tagged with:
- `Environment`: poc
- `Purpose`: (Resource-specific)
- `DeployedBy`: Bicep
- `Region`: cace

### Security Features Enabled

- **VM Security**:
  - Trusted Launch (Secure Boot + vTPM)
  - Azure Monitor Agent
  - Boot diagnostics
  - Automatic OS patching

- **Network Security**:
  - NSG flow logs (optional - not deployed by default)
  - Private endpoint support
  - No public IPs on VMs (Bastion only)

- **Identity Security**:
  - Key Vault soft delete (90 days)
  - Key Vault purge protection
  - Template deployment enabled

- **Monitoring**:
  - 90-day log retention
  - 10GB daily cap on Log Analytics
  - Sentinel threat detection

## Cost Optimization

### Deallocate VMs When Not in Use

```bash
# Stop all VMs
az vm deallocate --ids $(az vm list --query "[].id" -o tsv)

# Start when needed
az vm start --ids $(az vm list --query "[].id" -o tsv)
```

### Use Azure Dev/Test Pricing

If eligible:
1. Enable Dev/Test subscription
2. Redeploy with Dev/Test pricing
3. Save up to 40% on compute costs

### Reduce Log Analytics Costs

- Lower retention to 30 days
- Reduce daily cap to 5GB
- Disable unused data connectors

## Next Steps

1. **Deploy the infrastructure** using `deploy.sh`
2. **Configure Active Directory** on Domain Controllers
3. **Join member resources** to the domain
4. **Enable Sentinel data connectors** for Windows Security Events
5. **Create Sentinel analytics rules** for threat detection
6. **Test security scenarios** from Kali Linux
7. **Review and tune** Sentinel alerts
8. **Document findings** for security assessments

## Support & Troubleshooting

For deployment issues, refer to [DEPLOYMENT.md](./DEPLOYMENT.md)

For architecture questions, review this document and the inline comments in Bicep modules.
