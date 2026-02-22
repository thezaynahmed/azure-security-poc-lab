// ============================================================================
// VIRTUAL NETWORK MODULE
// Purpose: VNet with Subnets and Azure Bastion
// ============================================================================

@description('Azure region for resources')
param location string

@description('Virtual Network name')
param vnetName string

@description('Virtual Network address space')
param vnetAddressPrefix string

@description('Subnet configurations')
param subnets array

@description('NSG ID for DC subnet')
param nsgDcId string

@description('NSG ID for Member subnet')
param nsgMemberId string

@description('NSG ID for Client subnet')
param nsgClientId string

@description('NSG ID for Kali subnet')
param nsgKaliId string

@description('NSG ID for Bastion subnet')
param nsgBastionId string

@description('Azure Bastion name')
param bastionName string

@description('Bastion Public IP name')
param bastionPipName string

@description('Resource tags')
param tags object = {}

// ============================================================================
// VIRTUAL NETWORK
// ============================================================================

resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: subnets[0].name // snet-dc
        properties: {
          addressPrefix: subnets[0].addressPrefix
          networkSecurityGroup: {
            id: nsgDcId
          }
          privateEndpointNetworkPolicies: 'Disabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
      {
        name: subnets[1].name // snet-member
        properties: {
          addressPrefix: subnets[1].addressPrefix
          networkSecurityGroup: {
            id: nsgMemberId
          }
          privateEndpointNetworkPolicies: 'Disabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
      {
        name: subnets[2].name // snet-client
        properties: {
          addressPrefix: subnets[2].addressPrefix
          networkSecurityGroup: {
            id: nsgClientId
          }
          privateEndpointNetworkPolicies: 'Disabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
      {
        name: subnets[3].name // snet-kali
        properties: {
          addressPrefix: subnets[3].addressPrefix
          networkSecurityGroup: {
            id: nsgKaliId
          }
          privateEndpointNetworkPolicies: 'Disabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
      {
        name: subnets[4].name // AzureBastionSubnet
        properties: {
          addressPrefix: subnets[4].addressPrefix
          networkSecurityGroup: {
            id: nsgBastionId
          }
        }
      }
    ]
    enableDdosProtection: false
  }
}

// ============================================================================
// PUBLIC IP FOR AZURE BASTION
// ============================================================================

resource bastionPip 'Microsoft.Network/publicIPAddresses@2024-01-01' = {
  name: bastionPipName
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
    idleTimeoutInMinutes: 4
  }
}

// ============================================================================
// AZURE BASTION
// ============================================================================

resource bastion 'Microsoft.Network/bastionHosts@2024-01-01' = {
  name: bastionName
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    enableTunneling: true
    enableIpConnect: true
    enableShareableLink: false
    enableKerberos: false
    disableCopyPaste: false
    enableFileCopy: true
    ipConfigurations: [
      {
        name: 'bastionIpConfig'
        properties: {
          subnet: {
            id: vnet.properties.subnets[4].id // AzureBastionSubnet
          }
          publicIPAddress: {
            id: bastionPip.id
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

output vnetId string = vnet.id
output vnetName string = vnet.name
output subnetIds array = [
  vnet.properties.subnets[0].id // snet-dc
  vnet.properties.subnets[1].id // snet-member
  vnet.properties.subnets[2].id // snet-client
  vnet.properties.subnets[3].id // snet-kali
  vnet.properties.subnets[4].id // AzureBastionSubnet
]
output bastionId string = bastion.id
output bastionName string = bastion.name
output bastionPipAddress string = bastionPip.properties.ipAddress
