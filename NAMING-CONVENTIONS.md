# Azure Security POC Lab - Naming Conventions Reference

## Overview

This document provides a comprehensive reference for the naming conventions used throughout the Azure Security POC Lab infrastructure. All resources follow the Azure Cloud Adoption Framework (CAF) naming guidelines with region-specific customization.

## Global Naming Pattern

```
[Abbreviation]-[Org]-[Workload]-[Env]-[Region]-[Instance]
```

### Components

| Component | Description | Example |
|-----------|-------------|---------|
| **Abbreviation** | Azure CAF resource type abbreviation | `vm`, `rg`, `vnet`, `nsg` |
| **Org** | Organization name | `contoso`, `fabrikam` |
| **Workload** | Workload or function | `dc`, `members`, `workstations`, `kali` |
| **Env** | Environment designation | `poc`, `dev`, `prod` |
| **Region** | Region code | `cace` (Canada Central) |
| **Instance** | Instance number (3 digits) | `001`, `002`, `003` |

## Region Code

**Canada Central**: `cace`

This deployment is specifically designed for Canada Central region and uses the region code consistently across all resources.

## Resource Type Abbreviations (CAF Compliant)

### Core Infrastructure

| Resource Type | Abbreviation | Pattern | Example |
|--------------|--------------|---------|---------|
| Resource Group | `rg` | `rg-[org]-[workload]-[env]-cace-[###]` | `rg-contoso-dc-poc-cace-001` |
| Virtual Network | `vnet` | `vnet-[org]-[env]-cace-[###]` | `vnet-contoso-poc-cace-001` |
| Subnet | `snet` | `snet-[workload]` | `snet-dc`, `snet-member` |
| Network Security Group | `nsg` | `nsg-[org]-[workload]-[env]-cace-[###]` | `nsg-contoso-dc-poc-cace-001` |
| Network Interface | `nic` | `nic-[vmname]` | `nic-vm-contoso-dc-poc-cace-001` |
| Public IP Address | `pip` | `pip-[org]-[resource]-[env]-cace-[###]` | `pip-contoso-bastion-poc-cace-001` |

### Compute

| Resource Type | Abbreviation | Pattern | Example |
|--------------|--------------|---------|---------|
| Virtual Machine | `vm` | `vm-[org]-[workload]-[env]-cace-[###]` | `vm-contoso-dc-poc-cace-001` |
| OS Disk | `osdisk` | `osdisk-[vmname]` | `osdisk-vm-contoso-dc-poc-cace-001` |
| Availability Set | `avail` | `avail-[org]-[workload]-[env]-cace-[###]` | `avail-contoso-dc-poc-cace-001` |

### Security & Identity

| Resource Type | Abbreviation | Pattern | Example |
|--------------|--------------|---------|---------|
| Key Vault | `kv` | `kv[org][env]cace[###]` (no hyphens, max 24 chars) | `kvcontosopoccace001` |
| Azure Bastion | `bas` | `bas-[org]-[env]-cace-[###]` | `bas-contoso-poc-cace-001` |

### Monitoring

| Resource Type | Abbreviation | Pattern | Example |
|--------------|--------------|---------|---------|
| Log Analytics Workspace | `lgw` | `lgw-[org]-[workload]-[env]-cace-[###]` | `lgw-contoso-dc-poc-cace-001` |

**Note**: Log Analytics uses the specific prefix `lgw-` as per the specification requirements.

## Resource Groups

### Naming Convention

```
rg-[org]-[workload]-[env]-cace-[instance]
```

### Resource Groups in This Deployment

| Resource Group | Purpose | Resources |
|----------------|---------|-----------|
| `rg-[org]-vnet-bastion-poc-cace-001` | Core Networking | VNet, Subnets, NSGs, Bastion |
| `rg-[org]-dc-poc-cace-001` | Domain Controllers | 2x Windows Server 2022 VMs |
| `rg-[org]-members-poc-cace-001` | Member Servers | 2x Windows Server 2022 VMs |
| `rg-[org]-workstations-poc-cace-001` | Workstations | 2x Windows 11 VMs |
| `rg-[org]-kali-poc-cace-001` | Attack Box | 1x Kali Linux VM |
| `rg-[org]-monitoring-poc-cace-001` | Monitoring & Secrets | 2x Log Analytics, 1x Key Vault |

## Virtual Machines

### Naming Convention

```
vm-[org]-[type]-[env]-cace-[###]
```

### VM Types and Naming

| VM Type | Prefix | Example | Computer Name |
|---------|--------|---------|---------------|
| Domain Controller | `vm-[org]-dc-poc-cace-###` | `vm-contoso-dc-poc-cace-001` | `vmconto001` (15 char limit) |
| Member Server | `vm-[org]-mbr-poc-cace-###` | `vm-contoso-mbr-poc-cace-001` | `vmconto001` |
| Workstation | `vm-[org]-wks-poc-cace-###` | `vm-contoso-wks-poc-cace-001` | `vmconto001` |
| Kali Linux | `vm-[org]-kali-poc-cace-###` | `vm-contoso-kali-poc-cace-001` | `vmconto001` |

**Note**: Computer names are truncated to meet the 15-character limit for Windows and compatibility requirements.

## Network Resources

### Virtual Network and Subnets

| Resource | Name | Address Space |
|----------|------|---------------|
| VNet | `vnet-[org]-poc-cace-001` | `192.168.0.0/16` |
| DC Subnet | `snet-dc` | `192.168.0.0/27` |
| Member Subnet | `snet-member` | `192.168.0.32/27` |
| Client Subnet | `snet-client` | `192.168.0.64/27` |
| Kali Subnet | `snet-kali` | `192.168.0.96/27` |
| Bastion Subnet | `AzureBastionSubnet` | `192.168.0.128/27` |

**Note**: `AzureBastionSubnet` is a fixed name required by Azure Bastion service.

### Network Security Groups

| NSG | Protects | Example Name |
|-----|----------|--------------|
| DC NSG | Domain Controller Subnet | `nsg-contoso-dc-poc-cace-001` |
| Member NSG | Member Server Subnet | `nsg-contoso-member-poc-cace-001` |
| Client NSG | Workstation Subnet | `nsg-contoso-client-poc-cace-001` |
| Kali NSG | Kali Linux Subnet | `nsg-contoso-kali-poc-cace-001` |
| Bastion NSG | Azure Bastion Subnet | `nsg-contoso-bastion-poc-cace-001` |

### Network Interfaces

Pattern: `nic-[vm-name]`

Examples:
- `nic-vm-contoso-dc-poc-cace-001`
- `nic-vm-contoso-mbr-poc-cace-001`
- `nic-vm-contoso-wks-poc-cace-001`

## Monitoring Resources

### Log Analytics Workspaces

| Workspace | Purpose | Example Name |
|-----------|---------|--------------|
| DC Workspace | Domain Controllers Only | `lgw-contoso-dc-poc-cace-001` |
| Shared Workspace | Members, Workstations, Kali | `lgw-contoso-shared-poc-cace-001` |

**Note**: Both workspaces have Azure Sentinel enabled with the solution name:
- `SecurityInsights(lgw-contoso-dc-poc-cace-001)`
- `SecurityInsights(lgw-contoso-shared-poc-cace-001)`

### Key Vault

Pattern: `kv[org][env]cace[###]` (no hyphens, max 24 characters)

Example: `kvcontosopoccace001`

**Constraints**:
- Max 24 characters
- Alphanumeric only (no hyphens or underscores)
- Must be globally unique
- Must start with a letter

## OS Disks

Pattern: `osdisk-[vm-name]`

Examples:
- `osdisk-vm-contoso-dc-poc-cace-001`
- `osdisk-vm-contoso-mbr-poc-cace-001`

## Tagging Strategy

All resources are tagged with:

```bicep
tags: {
  Environment: 'poc'          // Environment designation
  Purpose: '[Resource Purpose]' // Specific purpose (e.g., 'Domain Controller', 'Member Server')
  DeployedBy: 'Bicep'         // Deployment method
  Region: 'cace'              // Region code
}
```

### Tag Values by Resource Type

| Resource | Environment | Purpose | DeployedBy | Region |
|----------|-------------|---------|------------|--------|
| RG Network | poc | Core Networking | Bicep | cace |
| RG DC | poc | Domain Controllers | Bicep | cace |
| RG Members | poc | Member Servers | Bicep | cace |
| RG Workstations | poc | Workstations | Bicep | cace |
| RG Kali | poc | Attack Box | Bicep | cace |
| RG Monitoring | poc | Monitoring and Secrets | Bicep | cace |

## Naming Convention Validation

### Manual Validation

Check naming compliance manually:

```bash
# List all resource groups
az group list --query "[?contains(name, 'cace')].name" -o table

# Verify naming pattern
az group list --query "[?contains(name, 'cace')].name" | grep -E "rg-[a-z]+-[a-z]+-[a-z]+-cace-[0-9]{3}"
```

### Automated Validation

Use the security scan script:

```bash
./security-scan.sh
```

The script validates:
- Resource group naming pattern
- VM naming pattern
- Consistency across all resources
- CAF compliance

## Examples by Organization

### Example 1: Contoso

```
Organization: contoso
Environment: poc
Region: cace

Resource Groups:
- rg-contoso-vnet-bastion-poc-cace-001
- rg-contoso-dc-poc-cace-001
- rg-contoso-members-poc-cace-001
- rg-contoso-workstations-poc-cace-001
- rg-contoso-kali-poc-cace-001
- rg-contoso-monitoring-poc-cace-001

VMs:
- vm-contoso-dc-poc-cace-001
- vm-contoso-dc-poc-cace-002
- vm-contoso-mbr-poc-cace-001
- vm-contoso-mbr-poc-cace-002
- vm-contoso-wks-poc-cace-001
- vm-contoso-wks-poc-cace-002
- vm-contoso-kali-poc-cace-001

Monitoring:
- lgw-contoso-dc-poc-cace-001
- lgw-contoso-shared-poc-cace-001
- kvcontosopoccace001
```

### Example 2: Fabrikam

```
Organization: fabrikam
Environment: poc
Region: cace

Resource Groups:
- rg-fabrikam-vnet-bastion-poc-cace-001
- rg-fabrikam-dc-poc-cace-001
- rg-fabrikam-members-poc-cace-001
- rg-fabrikam-workstations-poc-cace-001
- rg-fabrikam-kali-poc-cace-001
- rg-fabrikam-monitoring-poc-cace-001

VMs:
- vm-fabrikam-dc-poc-cace-001
- vm-fabrikam-dc-poc-cace-002
- vm-fabrikam-mbr-poc-cace-001
- vm-fabrikam-mbr-poc-cace-002
- vm-fabrikam-wks-poc-cace-001
- vm-fabrikam-wks-poc-cace-002
- vm-fabrikam-kali-poc-cace-001

Monitoring:
- lgw-fabrikam-dc-poc-cace-001
- lgw-fabrikam-shared-poc-cace-001
- kvfabrikampoccace001
```

## Best Practices

1. **Consistency**: Use the same organization name across all resources
2. **Case**: Always use lowercase for resource names
3. **Hyphens**: Use hyphens as separators (except Key Vault)
4. **Instance Numbers**: Always use 3-digit padding (001, 002, etc.)
5. **Region Code**: Always include the region code `cace`
6. **Validation**: Run security scan before deployment

## References

- [Azure CAF Resource Naming](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
- [Azure CAF Resource Abbreviations](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-abbreviations)
- [Azure Naming Rules and Restrictions](https://learn.microsoft.com/azure/azure-resource-manager/management/resource-name-rules)

---

**Strict Compliance Required** | **Validated by Security Scan** | **CAF Aligned**
