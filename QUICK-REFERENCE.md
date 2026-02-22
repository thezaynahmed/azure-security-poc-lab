# Azure Security POC Lab - Quick Reference Card

## Deployment Commands

```bash
# Quick Deploy (Interactive)
./deploy.sh

# Manual Deploy
az deployment sub create \
    --name "azure-security-poc-lab" \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="contoso" \
                 adminUsername="tbdadmin" \
                 adminPassword="YourPassword123!"
```

## Resource Naming

| Resource | Name Pattern | Example |
|----------|--------------|---------|
| Resource Group | rg-[org]-[workload]-poc-cace-001 | rg-contoso-dc-poc-cace-001 |
| Virtual Machine | vm-[org]-[type]-poc-cace-[###] | vm-contoso-dc-poc-cace-001 |
| Virtual Network | vnet-[org]-poc-cace-001 | vnet-contoso-poc-cace-001 |
| NSG | nsg-[org]-[type]-poc-cace-001 | nsg-contoso-dc-poc-cace-001 |
| Log Analytics | lgw-[org]-[type]-poc-cace-001 | lgw-contoso-dc-poc-cace-001 |
| Key Vault | kv-[org]-poc-cace[###] | kv-contoso-poc-cace001 |

## Network Layout

```
192.168.0.0/16 (VNet)
├── 192.168.0.0/27   → snet-dc (Domain Controllers)
├── 192.168.0.32/27  → snet-member (Member Servers)
├── 192.168.0.64/27  → snet-client (Workstations)
├── 192.168.0.96/27  → snet-kali (Kali Linux)
└── 192.168.0.128/27 → AzureBastionSubnet
```

## VM Inventory

| Name Pattern | Count | Size | OS | Subnet |
|--------------|-------|------|-----|--------|
| vm-[org]-dc-poc-cace-### | 2 | D2s_v3 | Win Server 2022 | snet-dc |
| vm-[org]-mbr-poc-cace-### | 2 | B2ms | Win Server 2022 | snet-member |
| vm-[org]-wks-poc-cace-### | 2 | B2ms | Windows 11 23H2 | snet-client |
| vm-[org]-kali-poc-cace-### | 1 | D2s_v3 | Kali 2024.2 | snet-kali |

## Default Credentials

**Source**: Key Vault (kv-[org]-poc-cace001)
- **Username**: tbdadmin
- **Password**: (set during deployment)

**Retrieve from CLI**:
```bash
az keyvault secret show --vault-name kv-contoso-poc-cace001 --name adminUsername --query value -o tsv
az keyvault secret show --vault-name kv-contoso-poc-cace001 --name adminPassword --query value -o tsv
```

## NSG Rules (Priority Reference)

**All NSGs follow zero-trust**:
- Allow rules: Priority 100-900
- Deny all: Priority 1000

### Domain Controller NSG
| Priority | Source | Destination Port | Protocol | Description |
|----------|--------|------------------|----------|-------------|
| 100 | Bastion | 3389 | TCP | RDP from Bastion |
| 200 | VNet | 53 | Any | DNS |
| 210 | VNet | 88 | Any | Kerberos |
| 220 | VNet | 135 | TCP | RPC Endpoint |
| 230 | VNet | 389 | Any | LDAP |
| 240 | VNet | 445 | TCP | SMB |
| 250 | VNet | 636 | TCP | LDAPS |
| 260 | VNet | 3268 | TCP | Global Catalog |
| 270 | VNet | 3269 | TCP | GC SSL |
| 280 | VNet | 49152-65535 | TCP | Dynamic RPC |
| 1000 | Any | Any | Any | **Deny All** |

### Member Server NSG
| Priority | Source | Destination Port | Protocol | Description |
|----------|--------|------------------|----------|-------------|
| 100 | Bastion | 3389 | TCP | RDP from Bastion |
| 200 | VNet | 5985, 5986 | TCP | WinRM |
| 300 | VNet | 80, 443 | TCP | HTTP/HTTPS |
| 1000 | Any | Any | Any | **Deny All** |

### Workstation & Kali NSG
| Priority | Source | Destination Port | Protocol | Description |
|----------|--------|------------------|----------|-------------|
| 100 | Bastion | 3389/22 | TCP | RDP/SSH from Bastion |
| 1000 | Any | Any | Any | **Deny All** |

## Active Directory Setup

### DC1 - Create Forest
```powershell
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

Install-ADDSForest `
    -DomainName "lab.local" `
    -DomainNetbiosName "LAB" `
    -ForestMode "WinThreshold" `
    -DomainMode "WinThreshold" `
    -InstallDns:$true `
    -SafeModeAdministratorPassword (ConvertTo-SecureString "SafeMode123!" -AsPlainText -Force) `
    -Force
```

### DC2 - Add Domain Controller
```powershell
Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools

Install-ADDSDomainController `
    -DomainName "lab.local" `
    -InstallDns:$true `
    -Credential (Get-Credential LAB\tbdadmin) `
    -SafeModeAdministratorPassword (ConvertTo-SecureString "SafeMode123!" -AsPlainText -Force) `
    -Force
```

### Join Members to Domain
```powershell
# Set DNS to DC IPs
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses "192.168.0.4","192.168.0.5"

# Test domain connectivity
Test-ComputerSecureChannel -Server "lab.local"

# Join domain
Add-Computer -DomainName "lab.local" -Credential (Get-Credential LAB\tbdadmin) -Restart -Force
```

## Sentinel Configuration

### Enable Data Connectors
1. Portal → Log Analytics Workspaces
2. Select workspace → "Sentinel"
3. "Data connectors" → Enable:
   - Windows Security Events via AMA
   - Syslog
   - Azure Activity
   - Security Events

### Create Analytics Rule (Example)
```kql
// Failed RDP Attempts
SecurityEvent
| where EventID == 4625
| where TimeGenerated > ago(1h)
| summarize FailedAttempts = count() by Computer, Account
| where FailedAttempts > 5
```

## Common Operations

### Connect via Bastion
```bash
# Portal Method
1. Portal → Virtual Machines → [VM Name]
2. Connect → Bastion
3. Enter: tbdadmin / [password from Key Vault]

# CLI Method (requires Azure CLI Bastion extension)
az network bastion ssh --name bas-contoso-poc-cace-001 \
                       --resource-group rg-contoso-vnet-bastion-poc-cace-001 \
                       --target-resource-id [VM_RESOURCE_ID] \
                       --auth-type password \
                       --username tbdadmin
```

### Deallocate/Start VMs (Cost Saving)
```bash
# Deallocate all VMs (stop billing)
az vm deallocate --ids $(az vm list --query "[].id" -o tsv)

# Start all VMs
az vm start --ids $(az vm list --query "[].id" -o tsv)

# Deallocate specific resource group
az vm deallocate --ids $(az vm list -g rg-contoso-workstations-poc-cace-001 --query "[].id" -o tsv)
```

### Query Sentinel Logs
```bash
# Via CLI
az monitor log-analytics query \
    --workspace [WORKSPACE_ID] \
    --analytics-query "SecurityEvent | where TimeGenerated > ago(1h) | take 10" \
    --output table
```

### Check Deployment Status
```bash
# List deployments
az deployment sub list --query "[?contains(name, 'azure-security-poc')].{Name:name, State:properties.provisioningState, Timestamp:properties.timestamp}" -o table

# View deployment operations
az deployment sub operation list --name "azure-security-poc-lab" --query "[].{Resource:properties.targetResource.resourceType, Status:properties.provisioningState}" -o table
```

## Security Lab Test Commands

### From Kali Linux (snet-kali)

```bash
# Network discovery
nmap -sn 192.168.0.0/16

# Service scan
nmap -sV -p- 192.168.0.4

# Vulnerability scan
nmap --script smb-vuln* -p445 192.168.0.0/27

# LLMNR/NBT-NS Poisoning
sudo responder -I eth0 -wrf

# Kerberoasting (after domain join)
impacket-GetUserSPNs lab.local/tbdadmin:password -dc-ip 192.168.0.4 -request
```

### From Domain-Joined Windows (PowerShell)

```powershell
# Domain recon
Get-ADDomain
Get-ADForest
Get-ADUser -Filter * | Select Name, SamAccountName
Get-ADComputer -Filter * | Select Name, DNSHostName

# Network scanning
1..254 | ForEach-Object { Test-Connection -ComputerName "192.168.0.$_" -Count 1 -Quiet }

# Service enumeration
Get-Service -ComputerName vm-contoso-dc-poc-cace-001
```

## Troubleshooting

### Bastion Connection Issues
```bash
# Check Bastion status
az network bastion show --name bas-contoso-poc-cace-001 --resource-group rg-contoso-vnet-bastion-poc-cace-001 --query provisioningState

# Check NSG rules
az network nsg show --name nsg-contoso-bastion-poc-cace-001 --resource-group rg-contoso-vnet-bastion-poc-cace-001
```

### VM Extension Failures
```bash
# List extensions
az vm extension list --resource-group rg-contoso-dc-poc-cace-001 --vm-name vm-contoso-dc-poc-cace-001 -o table

# View extension logs (Windows)
# Connect via Bastion, then:
Get-ChildItem "C:\WindowsAzure\Logs\Plugins" -Recurse -Filter "*.log"
```

### Sentinel Data Not Flowing
```bash
# Check workspace
az monitor log-analytics workspace show --resource-group rg-contoso-monitoring-poc-cace-001 --workspace-name lgw-contoso-dc-poc-cace-001

# Verify AMA agent
az vm extension show --resource-group rg-contoso-dc-poc-cace-001 --vm-name vm-contoso-dc-poc-cace-001 --name AzureMonitorWindowsAgent
```

## Cost Monitoring

```bash
# View current costs (requires Cost Management API)
az consumption usage list --start-date 2024-02-01 --end-date 2024-02-21 --query "[?contains(instanceName, 'cace')].{Resource:instanceName, Cost:pretaxCost}" -o table

# Check VM costs
az vm list --query "[].{Name:name, Size:hardwareProfile.vmSize, ResourceGroup:resourceGroup}" -o table
```

## Cleanup Commands

```bash
# Delete all resources (DESTRUCTIVE)
ORG_NAME="contoso"

az group delete --name rg-${ORG_NAME}-vnet-bastion-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-dc-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-members-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-workstations-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-kali-poc-cace-001 --yes --no-wait
az group delete --name rg-${ORG_NAME}-monitoring-poc-cace-001 --yes --no-wait

# Verify deletion
az group list --query "[?contains(name, '${ORG_NAME}')].name" -o table
```

## Documentation Links

- **Full Deployment Guide**: [DEPLOYMENT.md](./DEPLOYMENT.md)
- **Architecture Details**: [ARCHITECTURE.md](./ARCHITECTURE.md)
- **Project Overview**: [README.md](./README.md)

## Support

For issues:
1. Check Bicep validation: `az bicep build --file main.bicep`
2. Review deployment logs: `az deployment sub operation list --name [deployment-name]`
3. Validate NSG rules: Check Azure Portal → Network Security Groups
4. Test connectivity: Use Azure Network Watcher

---

**Quick Deploy**: `./deploy.sh` | **Validate**: `az bicep build --file main.bicep` | **Cleanup**: See Cleanup Commands above
