// ============================================================================
// MONITORING MODULE
// Purpose: Log Analytics Workspaces with Sentinel + Key Vault for Secrets
// ============================================================================

@description('Azure region for resources')
param location string

@description('Log Analytics Workspace name for DC resource group')
param lgwDcName string

@description('Log Analytics Workspace name for shared resource groups')
param lgwSharedName string

@description('Key Vault name for storing secrets')
param keyVaultName string

@description('Administrator username to store in Key Vault')
@secure()
param adminUsername string

@description('Administrator password to store in Key Vault')
@secure()
param adminPassword string

@description('Resource tags')
param tags object = {}

// ============================================================================
// LOG ANALYTICS WORKSPACE - DOMAIN CONTROLLERS
// ============================================================================

resource lgwDc 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: lgwDcName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 90
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
    workspaceCapping: {
      dailyQuotaGb: 10
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// ============================================================================
// LOG ANALYTICS WORKSPACE - SHARED (Members, Workstations, Kali)
// ============================================================================

resource lgwShared 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: lgwSharedName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 90
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
    }
    workspaceCapping: {
      dailyQuotaGb: 10
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// ============================================================================
// AZURE SENTINEL - DC WORKSPACE
// ============================================================================

resource sentinelDc 'Microsoft.OperationsManagement/solutions@2015-11-01-preview' = {
  name: 'SecurityInsights(${lgwDc.name})'
  location: location
  tags: tags
  plan: {
    name: 'SecurityInsights(${lgwDc.name})'
    publisher: 'Microsoft'
    product: 'OMSGallery/SecurityInsights'
    promotionCode: ''
  }
  properties: {
    workspaceResourceId: lgwDc.id
  }
}

// ============================================================================
// AZURE SENTINEL - SHARED WORKSPACE
// ============================================================================

resource sentinelShared 'Microsoft.OperationsManagement/solutions@2015-11-01-preview' = {
  name: 'SecurityInsights(${lgwShared.name})'
  location: location
  tags: tags
  plan: {
    name: 'SecurityInsights(${lgwShared.name})'
    publisher: 'Microsoft'
    product: 'OMSGallery/SecurityInsights'
    promotionCode: ''
  }
  properties: {
    workspaceResourceId: lgwShared.id
  }
}

// ============================================================================
// KEY VAULT - CENTRAL SECRETS MANAGEMENT
// ============================================================================

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  tags: tags
  properties: {
    sku: {
      family: 'A'
      name: 'standard'
    }
    tenantId: subscription().tenantId
    enabledForDeployment: true
    enabledForTemplateDeployment: true
    enabledForDiskEncryption: false
    enableRbacAuthorization: false
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Allow'
    }
    accessPolicies: []
  }
}

// ============================================================================
// KEY VAULT SECRETS
// ============================================================================

resource secretAdminUsername 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: 'adminUsername'
  parent: keyVault
  properties: {
    value: adminUsername
    contentType: 'text/plain'
    attributes: {
      enabled: true
    }
  }
}

resource secretAdminPassword 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = {
  name: 'adminPassword'
  parent: keyVault
  properties: {
    value: adminPassword
    contentType: 'text/plain'
    attributes: {
      enabled: true
    }
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

output lgwDcId string = lgwDc.id
output lgwDcName string = lgwDc.name
output lgwSharedId string = lgwShared.id
output lgwSharedName string = lgwShared.name
output keyVaultId string = keyVault.id
output keyVaultName string = keyVault.name
output keyVaultUri string = keyVault.properties.vaultUri
