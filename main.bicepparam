using './main.bicep'

// ============================================================================
// Azure Security POC Lab - Parameter File
// ============================================================================

// Organization and Environment
param orgName = 'contoso'
param location = 'canadacentral'
param environment = 'poc'

// Credentials (Use Key Vault references or prompt during deployment)
// IMPORTANT: Replace with actual values or use --parameters syntax during deployment
param adminUsername = 'tbdadmin'
param adminPassword = '' // Will be prompted during deployment for security

// Network Configuration
param vnetAddressPrefix = '192.168.0.0/16'
param subnets = [
  {
    name: 'snet-dc'
    addressPrefix: '192.168.0.0/27'
  }
  {
    name: 'snet-member'
    addressPrefix: '192.168.0.32/27'
  }
  {
    name: 'snet-client'
    addressPrefix: '192.168.0.64/27'
  }
  {
    name: 'snet-kali'
    addressPrefix: '192.168.0.96/27'
  }
  {
    name: 'AzureBastionSubnet'
    addressPrefix: '192.168.0.128/27'
  }
]
