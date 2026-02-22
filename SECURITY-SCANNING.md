# Azure Security POC Lab - Security Scanning Guide

## Overview

This project includes comprehensive security scanning capabilities to validate infrastructure code against Azure security best practices, compliance requirements, and the specific zero-trust design principles of this security lab.

## Security Scanning Tools

### 1. Bicep Built-in Linter

**Purpose**: Validates Bicep syntax and checks for common issues

**Usage**:
```bash
az bicep build --file main.bicep
```

**What it checks**:
- Syntax errors
- Type validation
- Resource API version compatibility
- Parameter validation
- Deprecated features
- Unnecessary dependencies

### 2. PSRule for Azure

**Purpose**: Comprehensive Azure security and governance validation

**Installation**:
```bash
# Install PowerShell Core (if not already installed)
# Ubuntu/Debian:
wget https://packages.microsoft.com/config/ubuntu/20.04/packages-microsoft-prod.deb
sudo dpkg -i packages-microsoft-prod.deb
sudo apt-get update
sudo apt-get install -y powershell

# Install PSRule.Rules.Azure module
pwsh -Command "Install-Module -Name PSRule.Rules.Azure -Scope CurrentUser -Force"
```

**Usage**:
```bash
# Generate ARM template
az bicep build --file main.bicep --outfile main.json

# Run PSRule analysis
pwsh -Command "Assert-PSRule -InputPath . -Module PSRule.Rules.Azure -Format File -OutputFormat Yaml"
```

**What it checks**:
- Azure Well-Architected Framework alignment
- Security best practices
- Resource naming conventions
- Network security configurations
- Identity and access management
- Data protection
- Monitoring and logging
- Cost optimization
- Operational excellence

**Configuration**: `ps-rule.yaml`

### 3. Custom Security Rules

**Location**: `.ps-rule/Azure.Rule.yaml`

**Custom rules specific to this security lab**:

| Rule Name | Purpose | Severity |
|-----------|---------|----------|
| Local.Azure.VM.TrustedLaunch | Ensures all VMs use Trusted Launch with Secure Boot and vTPM | Error |
| Local.Azure.NSG.DenyAllInbound | Validates zero-trust NSG configuration (priority 1000) | Error |
| Local.Azure.KeyVault.SoftDelete | Ensures Key Vault protection (soft delete + purge protection) | Error |
| Local.Azure.VM.NoPublicIP | Verifies VMs don't have public IPs (Bastion-only access) | Error |
| Local.Azure.LogAnalytics.Sentinel | Validates Sentinel is enabled on Log Analytics | Warning |
| Local.Azure.VM.PremiumSSD | Ensures VMs use Premium SSD for performance | Warning |
| Local.Azure.VM.MonitoringAgent | Validates Azure Monitor Agent deployment | Error |
| Local.Azure.Naming.Convention | Enforces naming convention compliance | Warning |
| Local.Azure.Subnet.NSG | Ensures all subnets have NSG associations | Error |

### 4. Automated Security Scan Script

**Purpose**: Comprehensive automated security validation

**Usage**:
```bash
./security-scan.sh
```

**What it checks**:
1. Bicep build and validation
2. Bicep linter warnings/errors
3. ARM template generation
4. PSRule for Azure analysis (if installed)
5. NSG DenyAllInbound rules (zero-trust)
6. Trusted Launch configuration
7. Key Vault protection settings
8. Azure Monitor Agent deployment
9. Sentinel configuration
10. Premium SSD usage
11. Public IP restrictions
12. Naming convention compliance
13. Subnet NSG associations
14. Active Directory port configuration

## Security Scanning Workflow

### Pre-Deployment Validation

**Before deploying to Azure**:

```bash
# 1. Run security scan
./security-scan.sh

# 2. If issues found, fix and re-scan
# 3. Only deploy when security scan passes
./deploy.sh
```

### Continuous Validation

**During development**:

```bash
# Quick validation
az bicep build --file main.bicep

# Full security scan
./security-scan.sh

# Commit only after passing
git add .
git commit -m "Security validation passed"
```

### CI/CD Integration

**GitHub Actions Example**:

```yaml
name: Security Validation

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]

jobs:
  security-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Install Azure CLI
        run: |
          curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

      - name: Install PowerShell
        run: |
          wget https://packages.microsoft.com/config/ubuntu/20.04/packages-microsoft-prod.deb
          sudo dpkg -i packages-microsoft-prod.deb
          sudo apt-get update
          sudo apt-get install -y powershell

      - name: Install PSRule for Azure
        run: |
          pwsh -Command "Install-Module -Name PSRule.Rules.Azure -Scope CurrentUser -Force"

      - name: Run Security Scan
        run: |
          chmod +x security-scan.sh
          ./security-scan.sh
```

**Azure DevOps Pipeline Example**:

```yaml
trigger:
  branches:
    include:
      - main

pool:
  vmImage: 'ubuntu-latest'

steps:
  - task: PowerShell@2
    displayName: 'Install PSRule for Azure'
    inputs:
      targetType: 'inline'
      script: |
        Install-Module -Name PSRule.Rules.Azure -Scope CurrentUser -Force

  - task: Bash@3
    displayName: 'Run Security Scan'
    inputs:
      targetType: 'filePath'
      filePath: './security-scan.sh'
```

## Security Checklist

Use this checklist to validate security posture manually:

### Network Security

- [ ] All NSGs have DenyAllInbound at priority 1000
- [ ] All subnets have NSG associations
- [ ] No VMs have public IPs (except Bastion)
- [ ] Azure Bastion deployed for secure access
- [ ] DC NSG allows all AD DS ports (53, 88, 135, 389, 445, 636, 3268, 3269, 49152-65535)
- [ ] RDP/SSH only from Bastion subnet
- [ ] Network segmentation implemented (separate subnets per workload)

### Compute Security

- [ ] All VMs use Trusted Launch
- [ ] Secure Boot enabled
- [ ] vTPM enabled
- [ ] Premium SSD for OS disks
- [ ] Azure Monitor Agent installed
- [ ] Dependency Agent installed
- [ ] Automatic OS patching enabled
- [ ] Boot diagnostics enabled
- [ ] No unnecessary VM extensions

### Identity & Access

- [ ] Key Vault deployed for secrets
- [ ] Key Vault soft delete enabled (90 days)
- [ ] Key Vault purge protection enabled
- [ ] Admin credentials stored in Key Vault
- [ ] No hardcoded credentials in code
- [ ] Managed identities where applicable

### Monitoring & Logging

- [ ] Two Log Analytics Workspaces deployed
- [ ] Sentinel enabled on both workspaces
- [ ] 90-day log retention
- [ ] Daily quota configured (10GB)
- [ ] VM insights enabled
- [ ] Network monitoring configured

### Compliance & Governance

- [ ] Naming conventions followed (CAF)
- [ ] Resource tagging implemented
- [ ] Resource groups organized by function
- [ ] Subscription-level deployment
- [ ] Documentation up to date

## Security Scanning Results

### Expected Output (Success)

```
========================================
Azure Security POC Lab - Security Scan
========================================

[1/5] Running Bicep build and validation...
✓ Bicep build successful

[2/5] Running Bicep linter...
✓ No linter warnings or errors

[3/5] Generating ARM template for analysis...
✓ ARM template generated: main.json

[4/5] Running PSRule for Azure security analysis...
✓ PSRule for Azure is installed
✓ PSRule analysis complete

[5/5] Running custom security checks...
Checking NSG DenyAllInbound rules...
✓ All NSGs have DenyAllInbound at priority 1000
Checking Trusted Launch configuration...
✓ VMs configured with Trusted Launch (Secure Boot + vTPM)
Checking Key Vault protection...
✓ Key Vault has soft delete, purge protection, and 90-day retention
Checking Azure Monitor Agent configuration...
✓ Azure Monitor Agents configured for all VMs
Checking Sentinel configuration...
✓ Sentinel configured on both Log Analytics Workspaces
Checking storage configuration...
✓ VMs configured with Premium SSD
Checking public IP configuration...
✓ VMs do not have public IPs (Bastion-only access)
Checking naming convention compliance...
✓ Naming conventions followed
Checking subnet NSG associations...
✓ All subnets have NSG associations
Checking Active Directory ports in DC NSG...
✓ All AD DS ports configured in DC NSG

========================================
Security Scan Summary
========================================
✓ All security checks passed!
Infrastructure is ready for secure deployment.
```

### Common Issues and Fixes

#### Issue: NSG Missing DenyAllInbound

**Error**:
```
✗ Missing DenyAllInbound rules in some NSGs
```

**Fix**:
Add to all NSG security rules:
```bicep
{
  name: 'DenyAllInbound'
  properties: {
    description: 'Zero-Trust: Deny all inbound traffic by default'
    protocol: '*'
    sourcePortRange: '*'
    destinationPortRange: '*'
    sourceAddressPrefix: '*'
    destinationAddressPrefix: '*'
    access: 'Deny'
    priority: 1000
    direction: 'Inbound'
  }
}
```

#### Issue: Trusted Launch Not Configured

**Error**:
```
✗ VMs not configured with Trusted Launch
```

**Fix**:
Add to VM properties:
```bicep
securityProfile: {
  securityType: 'TrustedLaunch'
  uefiSettings: {
    secureBootEnabled: true
    vTpmEnabled: true
  }
}
```

#### Issue: Key Vault Protection Incomplete

**Error**:
```
✗ Key Vault protection incomplete
```

**Fix**:
Add to Key Vault properties:
```bicep
enableSoftDelete: true
softDeleteRetentionInDays: 90
enablePurgeProtection: true
```

#### Issue: Naming Convention Violation

**Error**:
```
⚠ Naming convention issues found
```

**Fix**:
Ensure all resource names follow:
```
[Abbreviation]-[Org]-[Workload]-[Env]-cace-[Instance]

Examples:
- rg-contoso-dc-poc-cace-001
- vm-contoso-dc-poc-cace-001
- vnet-contoso-poc-cace-001
- nsg-contoso-dc-poc-cace-001
- lgw-contoso-dc-poc-cace-001
```

## Advanced Security Analysis

### PSRule Custom Module

For organization-specific rules, create custom PSRule modules:

```powershell
# Create custom module
New-PSRuleOption -Path ./.ps-rule/ps-rule.yaml

# Add custom baseline
# .ps-rule/Baseline.Rule.yaml
---
apiVersion: github.com/microsoft/PSRule/v1
kind: Baseline
metadata:
  name: SecurityPOCLab.Default
spec:
  rule:
    include:
      - 'Azure.*'
      - 'Local.*'
```

### Security Scanning Metrics

Track security posture over time:

```bash
# Generate security report
./security-scan.sh > security-report-$(date +%Y%m%d).txt

# Compare reports
diff security-report-20240201.txt security-report-20240221.txt
```

### Integration with Azure Policy

After deployment, validate with Azure Policy:

```bash
# List policy assignments
az policy assignment list --query "[].{Name:name, Policy:policyDefinitionId}" -o table

# Check compliance state
az policy state list --resource-group rg-contoso-dc-poc-cace-001 -o table
```

## References

- [PSRule for Azure Documentation](https://azure.github.io/PSRule.Rules.Azure/)
- [Azure Bicep Linter](https://learn.microsoft.com/azure/azure-resource-manager/bicep/linter)
- [Azure Security Baseline](https://learn.microsoft.com/security/benchmark/azure/)
- [Azure Well-Architected Framework](https://learn.microsoft.com/azure/architecture/framework/)
- [Azure CAF Resource Naming](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)

## Support

For security scanning issues:
1. Ensure all tools are installed (Azure CLI, PowerShell, PSRule)
2. Check script permissions: `chmod +x security-scan.sh`
3. Validate Bicep syntax first: `az bicep build --file main.bicep`
4. Review PSRule configuration: `ps-rule.yaml`
5. Check custom rules: `.ps-rule/Azure.Rule.yaml`

---

**Security First** | **Validate Before Deploy** | **Automate Everything**
