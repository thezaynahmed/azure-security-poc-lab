#!/bin/bash

# ============================================================================
# Azure Security POC Lab - Deployment Script
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Azure Security POC Lab Deployment${NC}"
echo -e "${GREEN}Region: Canada Central${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    echo -e "${RED}ERROR: Azure CLI is not installed${NC}"
    exit 1
fi

# Check if logged in
echo -e "${YELLOW}Checking Azure CLI authentication...${NC}"
az account show &> /dev/null || {
    echo -e "${RED}ERROR: Not logged in to Azure CLI${NC}"
    echo -e "${YELLOW}Please run: az login${NC}"
    exit 1
}

# Get current subscription
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
echo -e "${GREEN}Using subscription: ${SUBSCRIPTION_NAME} (${SUBSCRIPTION_ID})${NC}"
echo ""

# Prompt for organization name
read -p "Enter organization name (default: contoso): " ORG_NAME
ORG_NAME=${ORG_NAME:-contoso}

# Prompt for admin credentials
read -p "Enter admin username (default: tbdadmin): " ADMIN_USERNAME
ADMIN_USERNAME=${ADMIN_USERNAME:-tbdadmin}

echo -e "${YELLOW}Enter admin password (will be hidden):${NC}"
read -s ADMIN_PASSWORD
echo ""

if [ -z "$ADMIN_PASSWORD" ]; then
    echo -e "${RED}ERROR: Admin password cannot be empty${NC}"
    exit 1
fi

# Validate Bicep files
echo -e "${YELLOW}Validating Bicep templates...${NC}"
az bicep build --file main.bicep

if [ $? -ne 0 ]; then
    echo -e "${RED}ERROR: Bicep validation failed${NC}"
    exit 1
fi

echo -e "${GREEN}Bicep validation successful${NC}"
echo ""

# What-If deployment
echo -e "${YELLOW}Running What-If analysis...${NC}"
az deployment sub what-if \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="${ORG_NAME}" \
                 adminUsername="${ADMIN_USERNAME}" \
                 adminPassword="${ADMIN_PASSWORD}"

echo ""
read -p "Do you want to proceed with the deployment? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo -e "${YELLOW}Deployment cancelled${NC}"
    exit 0
fi

# Deploy
echo -e "${GREEN}Starting deployment...${NC}"
DEPLOYMENT_NAME="azure-security-poc-lab-$(date +%Y%m%d-%H%M%S)"

az deployment sub create \
    --name "${DEPLOYMENT_NAME}" \
    --location canadacentral \
    --template-file main.bicep \
    --parameters orgName="${ORG_NAME}" \
                 adminUsername="${ADMIN_USERNAME}" \
                 adminPassword="${ADMIN_PASSWORD}"

if [ $? -eq 0 ]; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Deployment completed successfully!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "${GREEN}Resource Groups Created:${NC}"
    echo "  - rg-${ORG_NAME}-vnet-bastion-poc-cace-001"
    echo "  - rg-${ORG_NAME}-dc-poc-cace-001"
    echo "  - rg-${ORG_NAME}-members-poc-cace-001"
    echo "  - rg-${ORG_NAME}-workstations-poc-cace-001"
    echo "  - rg-${ORG_NAME}-kali-poc-cace-001"
    echo "  - rg-${ORG_NAME}-monitoring-poc-cace-001"
    echo ""
    echo -e "${GREEN}Next Steps:${NC}"
    echo "  1. Connect to VMs via Azure Bastion"
    echo "  2. Configure Active Directory on Domain Controllers"
    echo "  3. Join member servers and workstations to domain"
    echo "  4. Review Sentinel dashboards in Log Analytics Workspaces"
    echo ""
else
    echo -e "${RED}Deployment failed. Check the error messages above.${NC}"
    exit 1
fi
