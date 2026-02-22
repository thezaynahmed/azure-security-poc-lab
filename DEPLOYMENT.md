# Azure Security POC Lab - Deployment Guide

## Overview

This Bicep deployment creates a comprehensive Azure Security POC Lab environment in Canada Central, featuring:

- **6 Resource Groups** organized by function
- **2 Domain Controllers** (Windows Server 2022)
- **2 Member Servers** (Windows Server 2022)
- **2 Workstations** (Windows 11)
- **1 Kali Linux Attack Box**
- **Azure Bastion** for secure access
- **2 Log Analytics Workspaces** with Azure Sentinel
- **Key Vault** for centralized secret management
- **Zero-Trust NSG Configuration** with DenyAllInbound at priority 1000

## Architecture

### Resource Groups

```
rg-[org]-vnet-bastion-poc-cace-001    → Core Networking (VNet, Bastion, NSGs)
rg-[org]-dc-poc-cace-001              → Domain Controllers (2x VMs)
rg-[org]-members-poc-cace-001         → Member Servers (2x VMs)
rg-[org]-workstations-poc-cace-001    → Workstations (2x VMs)
rg-[org]-kali-poc-cace-001            → Kali Linux Attack Box (1x VM)
rg-[org]-monitoring-poc-cace-001      → Monitoring (2x Log Analytics + Key Vault)
```

### Network Layout (192.168.0.0/16)

| Subnet | CIDR | Purpose |
|--------|------|---------|
| snet-dc | 192.168.0.0/27 | Domain Controllers |
| snet-member | 192.168.0.32/27 | Member Servers |
| snet-client | 192.168.0.64/27 | Workstations |
| snet-kali | 192.168.0.96/27 | Kali Linux Attack Box |
| AzureBastionSubnet | 192.168.0.128/27 | Azure Bastion |

### VM Specifications

| VM Type | Count | Size | OS |
|---------|-------|------|-----|
| Domain Controllers | 2 | Standard_D2s_v3 | Windows Server 2022 Datacenter (Azure Edition Core) |
| Member Servers | 2 | Standard_B2ms | Windows Server 2022 Datacenter (Azure Edition Core) |
| Workstations | 2 | Standard_B2ms | Windows 11 23H2 Pro |
| Kali Linux | 1 | Standard_D2s_v3 | Kali Linux 2024.2 |

### Security Features

#### Network Security Groups (Zero-Trust)

All NSGs follow zero-trust principles:
- **DenyAllInbound** rule at priority 1000
- All allow rules have priority < 1000
- RDP/SSH access only via Azure Bastion
- DC NSG allows all AD DS ports (53, 88, 135, 389, 445, 636, 3268, 3269, 49152-65535)

#### Monitoring & SIEM

- **lgw-[org]-dc-poc-cace-001**: Dedicated to Domain Controllers
- **lgw-[org]-shared-poc-cace-001**: Shared by Members, Workstations, Kali
- **Azure Sentinel** enabled on both workspaces
- **Azure Monitor Agent** + **Dependency Agent** on all VMs

#### Identity & Secrets

- **Key Vault** stores admin credentials
  - `adminUsername`: tbdadmin
  - `adminPassword`: (secure string)
- All VMs reference these secrets

## Prerequisites

1. **Azure CLI** (v2.31+)
2. **Bicep CLI** (included with Azure CLI)
3. **Azure Subscription** with Owner or Contributor + User Access Administrator roles
4. **Permissions**:
   - Create resource groups at subscription level
   - Deploy VMs, networking, monitoring resources

## Deployment Instructions

### Option 1: Using the Deployment Script (Recommended)

```bash
chmod +x deploy.sh
./deploy.sh
```

The script will:
1. Validate Azure CLI authentication
2. Prompt for organization name and credentials
3. Run Bicep validation
4. Execute What-If analysis
5. Deploy the infrastructure

### Option 2: Manual Deployment

```bash
# 1. Validate Bicep
az bicep build --file main.bicep

# 2. What-If Analysis
az deployment sub what-if \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="contoso" \
                 adminUsername="tbdadmin" \
                 adminPassword="YourSecurePassword123!"

# 3. Deploy
az deployment sub create \
    --name "azure-security-poc-lab" \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="contoso" \
                 adminUsername="tbdadmin" \
                 adminPassword="YourSecurePassword123!"
```

### Option 3: Using Parameter File

```bash
# Edit main.bicepparam with your values
az deployment sub create \
    --name "azure-security-poc-lab" \
    --location canadacentral \
    --template-file main.bicep \
    --parameters main.bicepparam \
    --parameters adminPassword="YourSecurePassword123!"
```

## Post-Deployment Steps

### 1. Connect to VMs via Azure Bastion

Navigate to the Azure Portal:
- Go to Virtual Machines
- Select a VM
- Click "Connect" → "Bastion"
- Use credentials from Key Vault

### 2. Configure Active Directory

**On Domain Controller 1 (vm-[org]-dc-poc-cace-001):**

```powershell
# Install AD DS Role
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Promote to Domain Controller
Install-ADDSForest `
    -DomainName "lab.local" `
    -DomainNetbiosName "LAB" `
    -ForestMode "WinThreshold" `
    -DomainMode "WinThreshold" `
    -InstallDns:$true `
    -SafeModeAdministratorPassword (ConvertTo-SecureString "YourSafeModePassword123!" -AsPlainText -Force) `
    -Force
```

**On Domain Controller 2 (vm-[org]-dc-poc-cace-002):**

```powershell
# Install AD DS Role
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

# Join as Additional Domain Controller
Install-ADDSDomainController `
    -DomainName "lab.local" `
    -InstallDns:$true `
    -Credential (Get-Credential) `
    -SafeModeAdministratorPassword (ConvertTo-SecureString "YourSafeModePassword123!" -AsPlainText -Force) `
    -Force
```

### 3. Join Member Servers and Workstations to Domain

**Update DNS Settings:**

```powershell
# Get DC private IPs from Azure Portal or deployment outputs
$DC1_IP = "192.168.0.4"  # Example
$DC2_IP = "192.168.0.5"  # Example

# Set DNS servers
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses $DC1_IP,$DC2_IP

# Join domain
Add-Computer -DomainName "lab.local" -Credential (Get-Credential) -Restart
```

### 4. Configure Sentinel

1. Navigate to Azure Portal → Log Analytics Workspaces
2. Select **lgw-[org]-dc-poc-cace-001** or **lgw-[org]-shared-poc-cace-001**
3. Go to "Sentinel" → "Data connectors"
4. Enable connectors:
   - Windows Security Events
   - Syslog (for Kali)
   - Azure Activity
   - Azure AD Identity Protection

### 5. Test Security Lab Scenarios

**Kali Linux Attack Box:**

```bash
# Connect via Bastion (SSH)
# Username/password from Key Vault

# Update Kali
sudo apt update && sudo apt upgrade -y

# Install additional tools
sudo apt install -y nmap metasploit-framework
```

**Penetration Testing Examples:**

```bash
# Network discovery
nmap -sn 192.168.0.0/16

# Service enumeration
nmap -sV -p- 192.168.0.4

# Check for SMB vulnerabilities
nmap --script smb-vuln* -p445 192.168.0.4
```

## Validation

### Verify Deployment

```bash
# List resource groups
az group list --query "[?contains(name, 'cace')].name" -o table

# Check VMs
az vm list --query "[].{Name:name, ResourceGroup:resourceGroup, PowerState:powerState}" -o table

# Verify Log Analytics Workspaces
az monitor log-analytics workspace list --query "[].{Name:name, ResourceGroup:resourceGroup}" -o table

# Check Key Vault
az keyvault list --query "[?contains(name, 'cace')].name" -o table
```

### Test Connectivity

```bash
# Test Bastion connectivity (from Azure Portal)
# 1. Go to VM → Connect → Bastion
# 2. Enter credentials from Key Vault
# 3. Verify RDP/SSH session opens
```

## Troubleshooting

### Common Issues

1. **Bicep Validation Errors**
   ```bash
   az bicep build --file main.bicep
   ```

2. **Deployment Failures**
   ```bash
   # View deployment operations
   az deployment sub operation list --name "azure-security-poc-lab"
   ```

3. **VM Extension Failures**
   ```bash
   # Check VM extensions
   az vm extension list --resource-group rg-[org]-dc-poc-cace-001 --vm-name vm-[org]-dc-poc-cace-001
   ```

4. **Network Connectivity Issues**
   - Verify NSG rules allow traffic
   - Check subnet associations
   - Verify DNS configuration

## Cost Estimation

**Approximate Monthly Cost (Canada Central):**

| Resource | Quantity | Est. Monthly Cost (CAD) |
|----------|----------|-------------------------|
| VMs (Standard_D2s_v3) | 3 | $450 |
| VMs (Standard_B2ms) | 4 | $280 |
| Azure Bastion (Standard) | 1 | $225 |
| Log Analytics (100GB) | 2 | $400 |
| Storage (Premium SSD) | 7 VMs | $140 |
| **Total** | | **~$1,495/month** |

**Cost Optimization:**
- Deallocate VMs when not in use
- Use Azure Dev/Test pricing if eligible
- Reduce Log Analytics retention period
- Use Basic Bastion tier for dev/test

## Cleanup

### Delete All Resources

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

### Selective Cleanup

```bash
# Stop VMs to save costs (without deletion)
az vm deallocate --ids $(az vm list --query "[].id" -o tsv)

# Start VMs when needed
az vm start --ids $(az vm list --query "[].id" -o tsv)
```

## References

- [Azure Bicep Documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure CAF Naming Conventions](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
- [Azure Sentinel Documentation](https://learn.microsoft.com/azure/sentinel/)
- [Azure Bastion Documentation](https://learn.microsoft.com/azure/bastion/)
- [Active Directory on Azure VMs](https://learn.microsoft.com/azure/architecture/example-scenario/identity/adds-extend-domain)
