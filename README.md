# Azure Security POC Lab - Bicep Infrastructure as Code

A comprehensive, production-ready Bicep deployment for an Azure Security POC Lab environment in Canada Central, featuring zero-trust network architecture, Azure Sentinel SIEM, and dedicated infrastructure for security testing and Active Directory scenarios.

## Project Overview

This repository contains modular Bicep templates for deploying a complete security lab environment with:

- **7 Virtual Machines**: 2 Domain Controllers, 2 Member Servers, 2 Workstations, 1 Kali Linux
- **6 Resource Groups**: Organized by function for clean separation
- **Zero-Trust Networking**: NSGs with default-deny at priority 1000
- **Azure Sentinel**: Dual Log Analytics Workspaces with SIEM enabled
- **Secure Access**: Azure Bastion for RDP/SSH (no public IPs on VMs)
- **Centralized Secrets**: Key Vault for credential management

## Quick Start

```bash
# 1. Clone and navigate
cd azure-security-poc-lab

# 2. Deploy (interactive)
chmod +x deploy.sh
./deploy.sh

# 3. Follow prompts for:
#    - Organization name (e.g., contoso)
#    - Admin username (default: tbdadmin)
#    - Admin password (secure)
```

## Project Structure

```
.
├── main.bicep                    # Subscription-level orchestration
├── main.bicepparam               # Parameter file template
├── deploy.sh                     # Automated deployment script
├── security-scan.sh              # Security validation script
├── modules/
│   ├── monitoring.bicep          # Log Analytics + Sentinel + Key Vault
│   ├── nsg.bicep                 # Network Security Groups (Zero-Trust)
│   ├── vnet.bicep                # Virtual Network + Azure Bastion
│   └── compute.bicep             # Virtual Machines + Monitoring Agents
├── .ps-rule/
│   └── Azure.Rule.yaml           # Custom PSRule security rules
├── ps-rule.yaml                  # PSRule configuration
├── DEPLOYMENT.md                 # Comprehensive deployment guide
├── ARCHITECTURE.md               # Architecture diagrams and design
├── SECURITY-SCANNING.md          # Security scanning guide
├── NAMING-CONVENTIONS.md         # Naming conventions reference
├── QUICK-REFERENCE.md            # Quick reference card
└── README.md                     # This file
```

## Key Features

### Naming Convention Compliance

Follows [Azure CAF Resource Naming](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming):

**Pattern**: `[Abbreviation]-[Org]-[Workload]-[Env]-cace-[Instance]`

**Examples**:
- `rg-contoso-dc-poc-cace-001` (Resource Group)
- `vm-contoso-dc-poc-cace-001` (Virtual Machine)
- `vnet-contoso-poc-cace-001` (Virtual Network)
- `lgw-contoso-dc-poc-cace-001` (Log Analytics Workspace)

### Network Architecture

**VNet**: `192.168.0.0/16`

| Subnet | CIDR | Purpose | NSG Rules |
|--------|------|---------|-----------|
| snet-dc | 192.168.0.0/27 | Domain Controllers | AD DS ports + RDP from Bastion |
| snet-member | 192.168.0.32/27 | Member Servers | WinRM, HTTP/HTTPS + RDP from Bastion |
| snet-client | 192.168.0.64/27 | Workstations | RDP from Bastion only |
| snet-kali | 192.168.0.96/27 | Kali Linux | SSH from Bastion only |
| AzureBastionSubnet | 192.168.0.128/27 | Azure Bastion | Bastion-specific rules |

### Zero-Trust Security

All NSGs implement zero-trust with:
1. **DenyAllInbound** rule at priority 1000
2. Explicit allow rules with priority < 1000
3. No public IPs on VMs (Bastion-only access)
4. Network segmentation by workload type

### SIEM & Monitoring

**Dual Log Analytics Strategy**:
- **lgw-[org]-dc-poc-cace-001**: Dedicated to Domain Controllers
- **lgw-[org]-shared-poc-cace-001**: Shared by all other workloads

**Features**:
- Azure Sentinel enabled on both workspaces
- Azure Monitor Agent on all VMs
- Dependency Agent for network mapping
- 90-day retention, 10GB daily cap

## Prerequisites

- **Azure CLI** v2.31+ ([Install](https://learn.microsoft.com/cli/azure/install-azure-cli))
- **Azure Subscription** with Owner or Contributor role
- **Permissions**: Create resource groups at subscription scope

## Security Validation

**IMPORTANT**: Run security validation before deploying:

```bash
# Run comprehensive security scan
chmod +x security-scan.sh
./security-scan.sh
```

The security scan validates:
- Bicep syntax and linting
- NSG zero-trust configuration (DenyAllInbound at priority 1000)
- Trusted Launch configuration (Secure Boot + vTPM)
- Key Vault protection settings
- Azure Monitor Agent deployment
- Sentinel configuration
- Premium SSD usage
- No public IPs on VMs
- Naming convention compliance
- All AD DS ports configured

**All checks must pass before deployment.**

See [SECURITY-SCANNING.md](./SECURITY-SCANNING.md) for detailed security scanning documentation.

## Deployment Options

### Option 1: Interactive Script (Recommended)

```bash
./deploy.sh
```

Includes validation, what-if analysis, and confirmation prompts.

### Option 2: Manual Deployment

```bash
# Validate
az bicep build --file main.bicep

# What-If
az deployment sub what-if \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="contoso" \
                 adminUsername="tbdadmin" \
                 adminPassword="YourPassword123!"

# Deploy
az deployment sub create \
    --name "azure-security-poc-lab" \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="contoso" \
                 adminUsername="tbdadmin" \
                 adminPassword="YourPassword123!"
```

### Option 3: Using Parameter File

```bash
# Edit main.bicepparam
az deployment sub create \
    --location canadacentral \
    --template-file main.bicep \
    --parameters main.bicepparam \
    --parameters adminPassword="YourPassword123!"
```

## Post-Deployment

### 1. Connect via Azure Bastion

1. Navigate to Azure Portal
2. Go to Virtual Machines → Select a VM
3. Click "Connect" → "Bastion"
4. Use credentials from Key Vault

### 2. Configure Active Directory

**On Domain Controller 1**:
```powershell
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

Install-ADDSForest `
    -DomainName "lab.local" `
    -DomainNetbiosName "LAB" `
    -ForestMode "WinThreshold" `
    -DomainMode "WinThreshold" `
    -InstallDns:$true `
    -Force
```

**On Domain Controller 2**:
```powershell
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

Install-ADDSDomainController `
    -DomainName "lab.local" `
    -InstallDns:$true `
    -Force
```

### 3. Join Members to Domain

```powershell
# Set DNS to DCs
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses "192.168.0.4","192.168.0.5"

# Join domain
Add-Computer -DomainName "lab.local" -Restart
```

### 4. Enable Sentinel Data Connectors

1. Go to Log Analytics Workspaces
2. Select workspace → "Sentinel" → "Data connectors"
3. Enable:
   - Windows Security Events
   - Syslog (for Kali)
   - Azure Activity

## Security Lab Scenarios

### 1. Active Directory Attack Simulation

Use Kali Linux to test:
- Kerberoasting
- LLMNR/NBT-NS poisoning
- SMB relay attacks
- Pass-the-hash

### 2. Network Segmentation Testing

Validate NSG rules:
- Port scanning from Kali
- Lateral movement attempts
- Bastion-only access enforcement

### 3. SIEM Threat Detection

Generate and detect:
- Failed authentication attempts
- Brute-force attacks
- Suspicious PowerShell execution
- Network scanning

### 4. Credential Theft Detection

Simulate with Mimikatz:
- Credential dumping
- Golden/Silver ticket attacks
- Detection in Sentinel

## Cost Estimation

**Approximate Monthly Cost (Canada Central)**:

| Resource | Quantity | Est. Monthly Cost (CAD) |
|----------|----------|-------------------------|
| VMs (Standard_D2s_v3) | 3 | $450 |
| VMs (Standard_B2ms) | 4 | $280 |
| Azure Bastion (Standard) | 1 | $225 |
| Log Analytics (100GB) | 2 | $400 |
| Storage (Premium SSD) | 7 | $140 |
| **Total** | | **~$1,495/month** |

**Cost Optimization**:
```bash
# Deallocate VMs when not in use
az vm deallocate --ids $(az vm list --query "[].id" -o tsv)

# Start when needed
az vm start --ids $(az vm list --query "[].id" -o tsv)
```

## Documentation

- [DEPLOYMENT.md](./DEPLOYMENT.md) - Comprehensive deployment guide with troubleshooting
- [ARCHITECTURE.md](./ARCHITECTURE.md) - Architecture diagrams, design decisions, security scenarios
- [SECURITY-SCANNING.md](./SECURITY-SCANNING.md) - Security validation and scanning guide
- [NAMING-CONVENTIONS.md](./NAMING-CONVENTIONS.md) - Complete naming conventions reference
- [QUICK-REFERENCE.md](./QUICK-REFERENCE.md) - Quick reference card for common operations

## Cleanup

```bash
# Delete all resource groups
ORG_NAME="contoso"
az group delete --name rg-${ORG_NAME}-vnet-bastion-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-dc-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-members-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-workstations-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-kali-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-monitoring-poc-cace-001 --yes --no-wait
```

## Validation

```bash
# Validate Bicep syntax
az bicep build --file main.bicep

# List deployed resource groups
az group list --query "[?contains(name, 'cace')].name" -o table

# Check VMs
az vm list --query "[].{Name:name, ResourceGroup:resourceGroup, PowerState:powerState}" -o table

# Verify monitoring
az monitor log-analytics workspace list --query "[].{Name:name, ResourceGroup:resourceGroup}" -o table
```

## Technical Specifications

### Virtual Machine Images

| OS | Publisher | Offer | SKU |
|----|-----------|-------|-----|
| Windows Server 2022 | MicrosoftWindowsServer | WindowsServer | 2022-datacenter-azure-edition-core |
| Windows 11 23H2 | MicrosoftWindowsDesktop | Windows-11 | win11-23h2-pro |
| Kali Linux 2024.2 | kali-linux | kali | kali-2024-2 |

### VM Sizes

| Role | Size | vCPU | RAM | Cost/Hour (CAD) |
|------|------|------|-----|-----------------|
| Domain Controllers | Standard_D2s_v3 | 2 | 8GB | ~$0.21 |
| Member Servers | Standard_B2ms | 2 | 8GB | ~$0.10 |
| Workstations | Standard_B2ms | 2 | 8GB | ~$0.10 |
| Kali Linux | Standard_D2s_v3 | 2 | 8GB | ~$0.21 |

### Security Features

- **Trusted Launch** (Secure Boot + vTPM)
- **Premium SSD** managed disks
- **Automatic OS patching** (AutomaticByPlatform)
- **Boot diagnostics** enabled
- **No public IPs** (Bastion-only access)
- **Key Vault soft delete** (90 days)
- **Key Vault purge protection** enabled

## Troubleshooting

### Bicep Validation Errors

```bash
az bicep build --file main.bicep
```

### Deployment Failures

```bash
# View deployment operations
az deployment sub operation list --name "azure-security-poc-lab"
```

### VM Extension Failures

```bash
# Check extensions
az vm extension list --resource-group rg-[org]-dc-poc-cace-001 --vm-name vm-[org]-dc-poc-cace-001
```

## Contributing

This is a reference implementation for Azure Security POC Labs. Customize as needed for your environment.

## References

- [Azure Bicep Documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure CAF Naming Conventions](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
- [Azure Sentinel Documentation](https://learn.microsoft.com/azure/sentinel/)
- [Azure Bastion Documentation](https://learn.microsoft.com/azure/bastion/)
- [Active Directory on Azure VMs](https://learn.microsoft.com/azure/architecture/example-scenario/identity/adds-extend-domain)

## License

This project is provided as-is for educational and POC purposes.

---

**Deployed with Bicep** | **Azure Cloud Architect** | **Canada Central (canadacentral)**
