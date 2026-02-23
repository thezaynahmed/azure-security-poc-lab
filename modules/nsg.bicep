// ============================================================================
// NETWORK SECURITY GROUPS MODULE
// Purpose: Zero-Trust NSG Configuration with DenyAllInbound at Priority 1000
// ============================================================================

@description('Azure region for resources')
param location string

@description('NSG name for Domain Controller subnet')
param nsgDcName string

@description('NSG name for Member Server subnet')
param nsgMemberName string

@description('NSG name for Client/Workstation subnet')
param nsgClientName string

@description('NSG name for Kali subnet')
param nsgKaliName string

@description('NSG name for Azure Bastion subnet')
param nsgBastionName string

@description('Virtual Network address space')
param vnetAddressPrefix string

@description('Azure Bastion subnet prefix')
param bastionSubnetPrefix string

@description('Resource tags')
param tags object = {}

// ============================================================================
// NSG - DOMAIN CONTROLLERS
// ============================================================================

resource nsgDc 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgDcName
  location: location
  tags: tags
  properties: {
    securityRules: [
      // ALLOW RULES (Priority < 1000)
      {
        name: 'Allow-RDP-From-Bastion'
        properties: {
          description: 'Allow RDP from Azure Bastion'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: bastionSubnetPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-DNS-From-VNet'
        properties: {
          description: 'Allow DNS from VNet'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '53'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 200
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Kerberos-From-VNet'
        properties: {
          description: 'Allow Kerberos authentication from VNet'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '88'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 210
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-RPC-Endpoint-Mapper-From-VNet'
        properties: {
          description: 'Allow RPC Endpoint Mapper from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '135'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 220
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-LDAP-From-VNet'
        properties: {
          description: 'Allow LDAP from VNet'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '389'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 230
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-SMB-From-VNet'
        properties: {
          description: 'Allow SMB/CIFS from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '445'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 240
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-LDAPS-From-VNet'
        properties: {
          description: 'Allow LDAPS (Secure LDAP) from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '636'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 250
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Global-Catalog-From-VNet'
        properties: {
          description: 'Allow Global Catalog from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3268'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 260
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Global-Catalog-SSL-From-VNet'
        properties: {
          description: 'Allow Global Catalog SSL from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3269'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 270
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Dynamic-RPC-From-VNet'
        properties: {
          description: 'Allow Dynamic RPC ports from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '49152-65535'
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 280
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Azure-WireServer'
        properties: {
          description: 'Allow traffic from Azure Infrastructure (Wireserver/DNS/DHCP)'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '168.63.129.16'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 900
          direction: 'Inbound'
        }
      }
      // DENY ALL (Priority 1000)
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
    ]
  }
}

// ============================================================================
// NSG - MEMBER SERVERS
// ============================================================================

resource nsgMember 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgMemberName
  location: location
  tags: tags
  properties: {
    securityRules: [
      // ALLOW RULES (Priority < 1000)
      {
        name: 'Allow-RDP-From-Bastion'
        properties: {
          description: 'Allow RDP from Azure Bastion'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: bastionSubnetPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-WinRM-From-VNet'
        properties: {
          description: 'Allow WinRM for management from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: [
            '5985'
            '5986'
          ]
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 200
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-HTTP-HTTPS-From-VNet'
        properties: {
          description: 'Allow HTTP/HTTPS for web services from VNet'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: [
            '80'
            '443'
          ]
          sourceAddressPrefix: vnetAddressPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 300
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Azure-WireServer'
        properties: {
          description: 'Allow traffic from Azure Infrastructure (Wireserver/DNS/DHCP)'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '168.63.129.16'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 900
          direction: 'Inbound'
        }
      }
      // DENY ALL (Priority 1000)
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
    ]
  }
}

// ============================================================================
// NSG - CLIENT WORKSTATIONS
// ============================================================================

resource nsgClient 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgClientName
  location: location
  tags: tags
  properties: {
    securityRules: [
      // ALLOW RULES (Priority < 1000)
      {
        name: 'Allow-RDP-From-Bastion'
        properties: {
          description: 'Allow RDP from Azure Bastion'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: bastionSubnetPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Azure-WireServer'
        properties: {
          description: 'Allow traffic from Azure Infrastructure (Wireserver/DNS/DHCP)'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '168.63.129.16'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 900
          direction: 'Inbound'
        }
      }
      // DENY ALL (Priority 1000)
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
    ]
  }
}

// ============================================================================
// NSG - KALI LINUX (ATTACK BOX)
// ============================================================================

resource nsgKali 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgKaliName
  location: location
  tags: tags
  properties: {
    securityRules: [
      // ALLOW RULES (Priority < 1000)
      {
        name: 'Allow-SSH-From-Bastion'
        properties: {
          description: 'Allow SSH from Azure Bastion (Bastion supports SSH to Linux)'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '22'
          sourceAddressPrefix: bastionSubnetPrefix
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-Azure-WireServer'
        properties: {
          description: 'Allow traffic from Azure Infrastructure (Wireserver/DNS/DHCP)'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '168.63.129.16'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 900
          direction: 'Inbound'
        }
      }
      // DENY ALL (Priority 1000)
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
    ]
  }
}

// ============================================================================
// NSG - AZURE BASTION
// ============================================================================

resource nsgBastion 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgBastionName
  location: location
  tags: tags
  properties: {
    securityRules: [
      // INBOUND RULES
      {
        name: 'Allow-HTTPS-From-Internet'
        properties: {
          description: 'Allow HTTPS from Internet to Bastion'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: 'Internet'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-GatewayManager'
        properties: {
          description: 'Allow Gateway Manager'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: 'GatewayManager'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 110
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-AzureLoadBalancer'
        properties: {
          description: 'Allow Azure Load Balancer'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: 'AzureLoadBalancer'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 120
          direction: 'Inbound'
        }
      }
      {
        name: 'Allow-BastionHostCommunication'
        properties: {
          description: 'Allow Bastion Host to Host communication'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRanges: [
            '8080'
            '5701'
          ]
          sourceAddressPrefix: 'VirtualNetwork'
          destinationAddressPrefix: 'VirtualNetwork'
          access: 'Allow'
          priority: 130
          direction: 'Inbound'
        }
      }
      {
        name: 'DenyAllInbound'
        properties: {
          description: 'Deny all other inbound traffic'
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
      // OUTBOUND RULES
      {
        name: 'Allow-RDP-SSH-To-VNet'
        properties: {
          description: 'Allow RDP and SSH to target VMs'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRanges: [
            '22'
            '3389'
          ]
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          access: 'Allow'
          priority: 100
          direction: 'Outbound'
        }
      }
      {
        name: 'Allow-AzureCloud'
        properties: {
          description: 'Allow outbound to Azure Cloud'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'AzureCloud'
          access: 'Allow'
          priority: 110
          direction: 'Outbound'
        }
      }
      {
        name: 'Allow-BastionHostCommunication-Outbound'
        properties: {
          description: 'Allow Bastion Host to Host communication outbound'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRanges: [
            '8080'
            '5701'
          ]
          sourceAddressPrefix: 'VirtualNetwork'
          destinationAddressPrefix: 'VirtualNetwork'
          access: 'Allow'
          priority: 120
          direction: 'Outbound'
        }
      }
      {
        name: 'Allow-GetSessionInformation'
        properties: {
          description: 'Allow session and certificate validation'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '80'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'Internet'
          access: 'Allow'
          priority: 130
          direction: 'Outbound'
        }
      }
    ]
  }
}

// ============================================================================
// OUTPUTS
// ============================================================================

output nsgDcId string = nsgDc.id
output nsgMemberId string = nsgMember.id
output nsgClientId string = nsgClient.id
output nsgKaliId string = nsgKali.id
output nsgBastionId string = nsgBastion.id
