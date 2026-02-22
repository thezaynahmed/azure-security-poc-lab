#!/bin/bash

# ============================================================================
# Azure Security POC Lab - Security Scanning Script
# Tools: PSRule for Azure, Bicep Linter, Azure Security Checklist
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Azure Security POC Lab - Security Scan${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# ============================================================================
# STEP 1: Bicep Build and Validation
# ============================================================================

echo -e "${YELLOW}[1/5] Running Bicep build and validation...${NC}"
if az bicep build --file main.bicep --stdout > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Bicep build successful${NC}"
else
    echo -e "${RED}✗ Bicep build failed${NC}"
    az bicep build --file main.bicep
    exit 1
fi

# ============================================================================
# STEP 2: Bicep Linter (Built-in)
# ============================================================================

echo ""
echo -e "${YELLOW}[2/5] Running Bicep linter...${NC}"
LINT_OUTPUT=$(az bicep build --file main.bicep 2>&1 | grep -i "warning\|error" || true)

if [ -z "$LINT_OUTPUT" ]; then
    echo -e "${GREEN}✓ No linter warnings or errors${NC}"
else
    echo -e "${YELLOW}⚠ Linter findings:${NC}"
    echo "$LINT_OUTPUT"
fi

# ============================================================================
# STEP 3: Generate ARM Template for PSRule
# ============================================================================

echo ""
echo -e "${YELLOW}[3/5] Generating ARM template for analysis...${NC}"
az bicep build --file main.bicep --outfile main.json
echo -e "${GREEN}✓ ARM template generated: main.json${NC}"

# ============================================================================
# STEP 4: PSRule for Azure (if installed)
# ============================================================================

echo ""
echo -e "${YELLOW}[4/5] Running PSRule for Azure security analysis...${NC}"

# Check if PSRule is installed
if command -v pwsh &> /dev/null; then
    # Check if PSRule.Rules.Azure module is installed
    PSRULE_INSTALLED=$(pwsh -Command "Get-Module -ListAvailable PSRule.Rules.Azure" 2>/dev/null | grep -c "PSRule.Rules.Azure" || echo "0")

    if [ "$PSRULE_INSTALLED" -gt 0 ]; then
        echo -e "${GREEN}✓ PSRule for Azure is installed${NC}"
        echo ""

        # Run PSRule analysis
        pwsh -Command "
            \$results = Invoke-PSRule -InputPath . -Module PSRule.Rules.Azure -Format File -OutputFormat Yaml -Outcome Fail,Error,Warning
            if (\$results) {
                Write-Host '✓ PSRule analysis complete' -ForegroundColor Green
                \$results | Format-Table
            }
        " || echo -e "${YELLOW}⚠ PSRule analysis completed with findings${NC}"
    else
        echo -e "${YELLOW}⚠ PSRule.Rules.Azure module not installed${NC}"
        echo -e "${BLUE}To install:${NC}"
        echo -e "  pwsh -Command \"Install-Module -Name PSRule.Rules.Azure -Scope CurrentUser -Force\""
        echo ""
        echo -e "${BLUE}Skipping PSRule analysis...${NC}"
    fi
else
    echo -e "${YELLOW}⚠ PowerShell Core (pwsh) not installed${NC}"
    echo -e "${BLUE}To install on Linux:${NC}"
    echo -e "  wget https://packages.microsoft.com/config/ubuntu/20.04/packages-microsoft-prod.deb"
    echo -e "  sudo dpkg -i packages-microsoft-prod.deb"
    echo -e "  sudo apt-get update"
    echo -e "  sudo apt-get install -y powershell"
    echo ""
    echo -e "${BLUE}Skipping PSRule analysis...${NC}"
fi

# ============================================================================
# STEP 5: Custom Security Checks
# ============================================================================

echo ""
echo -e "${YELLOW}[5/5] Running custom security checks...${NC}"

ISSUES_FOUND=0

# Check 1: Verify NSG DenyAllInbound rules
echo -e "${BLUE}Checking NSG DenyAllInbound rules...${NC}"
NSG_DENY_COUNT=$(grep -c "name: 'DenyAllInbound'" modules/nsg.bicep)

if [ "$NSG_DENY_COUNT" -ge 5 ]; then
    # Verify they all have priority 1000
    PRIORITY_CHECK=$(grep -A 10 "name: 'DenyAllInbound'" modules/nsg.bicep | grep -c "priority: 1000")
    if [ "$PRIORITY_CHECK" -ge 5 ]; then
        echo -e "${GREEN}✓ All ${NSG_DENY_COUNT} NSGs have DenyAllInbound at priority 1000${NC}"
    else
        echo -e "${RED}✗ Some DenyAllInbound rules missing priority 1000${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
else
    echo -e "${RED}✗ Missing DenyAllInbound rules in some NSGs (found: $NSG_DENY_COUNT, expected: 5)${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 2: Verify Trusted Launch configuration
echo -e "${BLUE}Checking Trusted Launch configuration...${NC}"
if grep -q "securityType: 'TrustedLaunch'" modules/compute.bicep; then
    if grep -q "secureBootEnabled: true" modules/compute.bicep && grep -q "vTpmEnabled: true" modules/compute.bicep; then
        echo -e "${GREEN}✓ VMs configured with Trusted Launch (Secure Boot + vTPM)${NC}"
    else
        echo -e "${RED}✗ Trusted Launch incomplete (missing Secure Boot or vTPM)${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
else
    echo -e "${RED}✗ VMs not configured with Trusted Launch${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 3: Verify Key Vault protection
echo -e "${BLUE}Checking Key Vault protection...${NC}"
if grep -q "enableSoftDelete: true" modules/monitoring.bicep && \
   grep -q "enablePurgeProtection: true" modules/monitoring.bicep && \
   grep -q "softDeleteRetentionInDays: 90" modules/monitoring.bicep; then
    echo -e "${GREEN}✓ Key Vault has soft delete, purge protection, and 90-day retention${NC}"
else
    echo -e "${RED}✗ Key Vault protection incomplete${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 4: Verify Azure Monitor Agent deployment
echo -e "${BLUE}Checking Azure Monitor Agent configuration...${NC}"
if grep -q "AzureMonitorWindowsAgent" modules/compute.bicep && \
   grep -q "AzureMonitorLinuxAgent" modules/compute.bicep; then
    echo -e "${GREEN}✓ Azure Monitor Agents configured for all VMs${NC}"
else
    echo -e "${RED}✗ Azure Monitor Agents not configured${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 5: Verify Sentinel deployment
echo -e "${BLUE}Checking Sentinel configuration...${NC}"
if grep -q "SecurityInsights" modules/monitoring.bicep; then
    SENTINEL_COUNT=$(grep -c "SecurityInsights" modules/monitoring.bicep || echo "0")
    if [ "$SENTINEL_COUNT" -ge 2 ]; then
        echo -e "${GREEN}✓ Sentinel configured on both Log Analytics Workspaces${NC}"
    else
        echo -e "${YELLOW}⚠ Sentinel may not be on all workspaces${NC}"
    fi
else
    echo -e "${RED}✗ Sentinel not configured${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 6: Verify Premium SSD usage
echo -e "${BLUE}Checking storage configuration...${NC}"
if grep -q "storageAccountType: 'Premium_LRS'" modules/compute.bicep; then
    echo -e "${GREEN}✓ VMs configured with Premium SSD${NC}"
else
    echo -e "${RED}✗ VMs not using Premium SSD${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 7: Verify no public IPs on VMs (except Bastion)
echo -e "${BLUE}Checking public IP configuration...${NC}"
if ! grep -q "publicIPAddress" modules/compute.bicep; then
    echo -e "${GREEN}✓ VMs do not have public IPs (Bastion-only access)${NC}"
else
    echo -e "${RED}✗ VMs may have public IPs${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 8: Verify naming convention compliance
echo -e "${BLUE}Checking naming convention compliance...${NC}"
NAMING_ISSUES=0

# Check resource group naming
if grep -q 'rg-${orgName}' main.bicep; then
    echo -e "${GREEN}✓ Resource group naming follows convention${NC}"
else
    echo -e "${YELLOW}⚠ Resource group naming may not follow convention${NC}"
    NAMING_ISSUES=$((NAMING_ISSUES + 1))
fi

# Check VM naming in compute module (check for the actual pattern used)
if grep -q 'name: .${vmNamePrefix}-${environment}-${namingCode}' modules/compute.bicep; then
    echo -e "${GREEN}✓ VM naming follows convention${NC}"
else
    echo -e "${YELLOW}⚠ VM naming may not follow convention${NC}"
    NAMING_ISSUES=$((NAMING_ISSUES + 1))
fi

if [ "$NAMING_ISSUES" -eq 0 ]; then
    echo -e "${GREEN}✓ All naming conventions followed${NC}"
fi

# Check 9: Verify subnet NSG associations
echo -e "${BLUE}Checking subnet NSG associations...${NC}"
if grep -q "networkSecurityGroup" modules/vnet.bicep; then
    SUBNET_NSG_COUNT=$(grep -c "networkSecurityGroup:" modules/vnet.bicep || echo "0")
    if [ "$SUBNET_NSG_COUNT" -ge 5 ]; then
        echo -e "${GREEN}✓ All subnets have NSG associations${NC}"
    else
        echo -e "${RED}✗ Not all subnets have NSGs${NC}"
        ISSUES_FOUND=$((ISSUES_FOUND + 1))
    fi
else
    echo -e "${RED}✗ Subnets missing NSG associations${NC}"
    ISSUES_FOUND=$((ISSUES_FOUND + 1))
fi

# Check 10: Verify AD DS ports in DC NSG
echo -e "${BLUE}Checking Active Directory ports in DC NSG...${NC}"
AD_PORTS=("53" "88" "135" "389" "445" "636" "3268" "3269")
MISSING_PORTS=0

for port in "${AD_PORTS[@]}"; do
    if ! grep -q "destinationPortRange: '$port'" modules/nsg.bicep; then
        MISSING_PORTS=$((MISSING_PORTS + 1))
    fi
done

if [ "$MISSING_PORTS" -eq 0 ]; then
    echo -e "${GREEN}✓ All AD DS ports configured in DC NSG${NC}"
else
    echo -e "${YELLOW}⚠ ${MISSING_PORTS} AD DS ports may be missing${NC}"
fi

# ============================================================================
# SUMMARY
# ============================================================================

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Security Scan Summary${NC}"
echo -e "${BLUE}========================================${NC}"

if [ "$ISSUES_FOUND" -eq 0 ]; then
    echo -e "${GREEN}✓ All security checks passed!${NC}"
    echo -e "${GREEN}Infrastructure is ready for secure deployment.${NC}"
    exit 0
else
    echo -e "${RED}✗ ${ISSUES_FOUND} security issues found${NC}"
    echo -e "${YELLOW}Review the issues above and update the infrastructure code.${NC}"
    exit 1
fi
