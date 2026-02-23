targetScope = 'subscription'

// ============================================================================
// Azure Security POC Lab - Subscription-Level Deployment
// Region: Canada Central (canadacentral)
// Naming Convention: [Abbreviation]-[Org]-[Workload]-[Env]-cace-[Instance]
// ============================================================================

@description('Organization name for naming convention')
param orgName string = 'contoso'

@description('Azure region for all resources')
param location string = 'canadacentral'

@description('Environment designation')
param environment string = 'poc'

@description('Administrator username for VMs')
@secure()
param adminUsername string

@description('Administrator password for VMs')
@secure()
param adminPassword string

@description('Virtual Network address space')
param vnetAddressPrefix string = '192.168.0.0/16'

@description('Subnet configurations')
param subnets array = [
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

// ============================================================================
// VARIABLES - Naming Convention Implementation
// ============================================================================

var namingCode = 'cace'
var instanceSuffix = '001'

// Resource Group Names
var rgNetworkName = 'rg-${orgName}-vnet-bastion-${environment}-${namingCode}-${instanceSuffix}'
var rgDcName = 'rg-${orgName}-dc-${environment}-${namingCode}-${instanceSuffix}'
var rgMembersName = 'rg-${orgName}-members-${environment}-${namingCode}-${instanceSuffix}'
var rgWorkstationsName = 'rg-${orgName}-workstations-${environment}-${namingCode}-${instanceSuffix}'
var rgKaliName = 'rg-${orgName}-kali-${environment}-${namingCode}-${instanceSuffix}'
var rgMonitoringName = 'rg-${orgName}-monitoring-${environment}-${namingCode}-${instanceSuffix}'

// Resource Names
var vnetName = 'vnet-${orgName}-${environment}-${namingCode}-${instanceSuffix}'
var bastionName = 'bas-${orgName}-${environment}-${namingCode}-${instanceSuffix}'
var bastionPipName = 'pip-${orgName}-bastion-${environment}-${namingCode}-${instanceSuffix}'
var keyVaultName = 'kv${orgName}${environment}${namingCode}${instanceSuffix}' // Max 24 chars, no hyphens
var lgwDcName = 'lgw-${orgName}-dc-${environment}-${namingCode}-${instanceSuffix}'
var lgwSharedName = 'lgw-${orgName}-shared-${environment}-${namingCode}-${instanceSuffix}'

// NSG Names
var nsgDcName = 'nsg-${orgName}-dc-${environment}-${namingCode}-${instanceSuffix}'
var nsgMemberName = 'nsg-${orgName}-member-${environment}-${namingCode}-${instanceSuffix}'
var nsgClientName = 'nsg-${orgName}-client-${environment}-${namingCode}-${instanceSuffix}'
var nsgKaliName = 'nsg-${orgName}-kali-${environment}-${namingCode}-${instanceSuffix}'
var nsgBastionName = 'nsg-${orgName}-bastion-${environment}-${namingCode}-${instanceSuffix}'

// ============================================================================
// RESOURCE GROUPS
// ============================================================================

resource rgNetwork 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgNetworkName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Core Networking'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

resource rgDc 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgDcName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Domain Controllers'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

resource rgMembers 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgMembersName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Member Servers'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

resource rgWorkstations 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgWorkstationsName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Workstations'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

resource rgKali 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgKaliName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Attack Box'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

resource rgMonitoring 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgMonitoringName
  location: location
  tags: {
    Environment: environment
    Purpose: 'Monitoring and Secrets'
    DeployedBy: 'Bicep'
    Region: namingCode
  }
}

// ============================================================================
// MODULE: MONITORING (Deploy First - Dependencies)
// ============================================================================

module monitoring './modules/monitoring.bicep' = {
  name: 'deploy-monitoring'
  scope: rgMonitoring
  params: {
    location: location
    lgwDcName: lgwDcName
    lgwSharedName: lgwSharedName
    keyVaultName: keyVaultName
    adminUsername: adminUsername
    adminPassword: adminPassword
    tags: {
      Environment: environment
      Purpose: 'Monitoring and SIEM'
    }
  }
}

// ============================================================================
// MODULE: NETWORK SECURITY GROUPS
// ============================================================================

module nsgs './modules/nsg.bicep' = {
  name: 'deploy-nsgs'
  scope: rgNetwork
  params: {
    location: location
    nsgDcName: nsgDcName
    nsgMemberName: nsgMemberName
    nsgClientName: nsgClientName
    nsgKaliName: nsgKaliName
    nsgBastionName: nsgBastionName
    vnetAddressPrefix: vnetAddressPrefix
    bastionSubnetPrefix: '192.168.0.128/27'
    tags: {
      Environment: environment
      Purpose: 'Network Security'
    }
  }
}

// ============================================================================
// MODULE: VIRTUAL NETWORK
// ============================================================================

module vnet './modules/vnet.bicep' = {
  name: 'deploy-vnet'
  scope: rgNetwork
  params: {
    location: location
    vnetName: vnetName
    vnetAddressPrefix: vnetAddressPrefix
    subnets: subnets
    nsgDcId: nsgs.outputs.nsgDcId
    nsgMemberId: nsgs.outputs.nsgMemberId
    nsgClientId: nsgs.outputs.nsgClientId
    nsgKaliId: nsgs.outputs.nsgKaliId
    nsgBastionId: nsgs.outputs.nsgBastionId
    bastionName: bastionName
    bastionPipName: bastionPipName
    tags: {
      Environment: environment
      Purpose: 'Core Network'
    }
  }
  dependsOn: [
    nsgs
  ]
}

// ============================================================================
// MODULE: DOMAIN CONTROLLERS
// ============================================================================

module domainControllers './modules/compute.bicep' = {
  name: 'deploy-domain-controllers'
  scope: rgDc
  params: {
    location: location
    vmNamePrefix: 'vm-${orgName}-dc'
    vmCount: 2
    vmSize: 'Standard_D2s_v3'
    osType: 'Windows'
    osVersion: '2022-datacenter-azure-edition-core'
    subnetId: vnet.outputs.subnetIds[0] // snet-dc
    adminUsername: adminUsername
    adminPassword: adminPassword
    logAnalyticsWorkspaceId: monitoring.outputs.lgwDcId
    namingCode: namingCode
    environment: environment
    tags: {
      Environment: environment
      Purpose: 'Domain Controller'
      Role: 'Infrastructure'
    }
  }
  dependsOn: [
    vnet
    monitoring
  ]
}

// ============================================================================
// MODULE: MEMBER SERVERS
// ============================================================================

module memberServers './modules/compute.bicep' = {
  name: 'deploy-member-servers'
  scope: rgMembers
  params: {
    location: location
    vmNamePrefix: 'vm-${orgName}-mbr'
    vmCount: 2
    vmSize: 'Standard_B2ms'
    osType: 'Windows'
    osVersion: '2022-datacenter-azure-edition-core'
    subnetId: vnet.outputs.subnetIds[1] // snet-member
    adminUsername: adminUsername
    adminPassword: adminPassword
    logAnalyticsWorkspaceId: monitoring.outputs.lgwSharedId
    namingCode: namingCode
    environment: environment
    tags: {
      Environment: environment
      Purpose: 'Member Server'
      Role: 'Application'
    }
  }
  dependsOn: [
    vnet
    monitoring
  ]
}

// ============================================================================
// MODULE: WORKSTATIONS
// ============================================================================

module workstations './modules/compute.bicep' = {
  name: 'deploy-workstations'
  scope: rgWorkstations
  params: {
    location: location
    vmNamePrefix: 'vm-${orgName}-wks'
    vmCount: 2
    vmSize: 'Standard_B2ms'
    osType: 'Windows'
    osVersion: 'win11-23h2-pro'
    subnetId: vnet.outputs.subnetIds[2] // snet-client
    adminUsername: adminUsername
    adminPassword: adminPassword
    logAnalyticsWorkspaceId: monitoring.outputs.lgwSharedId
    namingCode: namingCode
    environment: environment
    tags: {
      Environment: environment
      Purpose: 'Workstation'
      Role: 'EndUser'
    }
  }
  dependsOn: [
    vnet
    monitoring
  ]
}

// ============================================================================
// MODULE: KALI LINUX ATTACK BOX
// ============================================================================

module kaliAttackBox './modules/compute.bicep' = {
  name: 'deploy-kali-attack-box'
  scope: rgKali
  params: {
    location: location
    vmNamePrefix: 'vm-${orgName}-kali'
    vmCount: 1
    vmSize: 'Standard_D2s_v3'
    osType: 'Linux'
    osVersion: 'kali-2025-1d'
    subnetId: vnet.outputs.subnetIds[3] // snet-kali
    adminUsername: adminUsername
    adminPassword: adminPassword
    logAnalyticsWorkspaceId: monitoring.outputs.lgwSharedId
    namingCode: namingCode
    environment: environment
    tags: {
      Environment: environment
      Purpose: 'Penetration Testing'
      Role: 'Security'
    }
  }
  dependsOn: [
    vnet
    monitoring
  ]
}

// ============================================================================
// OUTPUTS
// ============================================================================

output resourceGroupIds object = {
  network: rgNetwork.id
  dc: rgDc.id
  members: rgMembers.id
  workstations: rgWorkstations.id
  kali: rgKali.id
  monitoring: rgMonitoring.id
}

output vnetId string = vnet.outputs.vnetId
output vnetName string = vnet.outputs.vnetName
output bastionId string = vnet.outputs.bastionId

output keyVaultName string = monitoring.outputs.keyVaultName
output lgwDcId string = monitoring.outputs.lgwDcId
output lgwSharedId string = monitoring.outputs.lgwSharedId

output nsgIds object = {
  dc: nsgs.outputs.nsgDcId
  member: nsgs.outputs.nsgMemberId
  client: nsgs.outputs.nsgClientId
  kali: nsgs.outputs.nsgKaliId
  bastion: nsgs.outputs.nsgBastionId
}
