// ============================================================================
// COMPUTE MODULE
// Purpose: Deploy VMs (Windows/Linux) with Monitoring Extensions
// ============================================================================

@description('Azure region for resources')
param location string

@description('VM name prefix')
param vmNamePrefix string

@description('Number of VMs to deploy')
param vmCount int

@description('VM size')
param vmSize string

@description('OS Type: Windows or Linux')
@allowed([
  'Windows'
  'Linux'
])
param osType string

@description('OS version (e.g., 2022-datacenter-azure-edition-core, win11-23h2-pro, kali-2025-1d)')
param osVersion string

@description('Subnet ID for VM NICs')
param subnetId string

@description('Administrator username')
@secure()
param adminUsername string

@description('Administrator password')
@secure()
param adminPassword string

@description('Log Analytics Workspace ID for monitoring')
param logAnalyticsWorkspaceId string

@description('Naming code (e.g., cace)')
param namingCode string

@description('Environment (e.g., poc)')
param environment string

@description('Resource tags')
param tags object = {}

// ============================================================================
// IMAGE REFERENCES
// ============================================================================

var windowsServerImages = {
  '2022-datacenter-azure-edition-core': {
    publisher: 'MicrosoftWindowsServer'
    offer: 'WindowsServer'
    sku: '2022-datacenter-azure-edition-core'
    version: 'latest'
  }
  '2022-datacenter-azure-edition': {
    publisher: 'MicrosoftWindowsServer'
    offer: 'WindowsServer'
    sku: '2022-datacenter-azure-edition'
    version: 'latest'
  }
}

var windowsClientImages = {
  'win11-23h2-pro': {
    publisher: 'MicrosoftWindowsDesktop'
    offer: 'Windows-11'
    sku: 'win11-23h2-pro'
    version: 'latest'
  }
  'win11-23h2-ent': {
    publisher: 'MicrosoftWindowsDesktop'
    offer: 'Windows-11'
    sku: 'win11-23h2-ent'
    version: 'latest'
  }
}

var linuxImages = {
  'kali-2025-1d': {
    publisher: 'kali-linux'
    offer: 'kali'
    sku: 'kali-2025-1d'
    version: 'latest'
  }
  'ubuntu-2204': {
    publisher: 'Canonical'
    offer: '0001-com-ubuntu-server-jammy'
    sku: '22_04-lts-gen2'
    version: 'latest'
  }
}

// Determine the correct image reference
var imageReference = osType == 'Windows' ? (contains(windowsServerImages, osVersion) ? windowsServerImages[osVersion] : windowsClientImages[osVersion]) : linuxImages[?osVersion]

// ============================================================================
// NETWORK INTERFACES
// ============================================================================

resource nic 'Microsoft.Network/networkInterfaces@2024-01-01' = [for i in range(0, vmCount): {
  name: 'nic-${vmNamePrefix}-${environment}-${namingCode}-${padLeft(i + 1, 3, '0')}'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: subnetId
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
    enableAcceleratedNetworking: false
    enableIPForwarding: false
  }
}]

// ============================================================================
// VIRTUAL MACHINES
// ============================================================================

resource vm 'Microsoft.Compute/virtualMachines@2023-09-01' = [for i in range(0, vmCount): {
  name: '${vmNamePrefix}-${environment}-${namingCode}-${padLeft(i + 1, 3, '0')}'
  location: location
  tags: tags
  plan: osVersion == 'kali-2025-1d' ? {
    name: imageReference.sku
    publisher: imageReference.publisher
    product: imageReference.offer
  } : null
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: imageReference
      osDisk: {
        name: 'osdisk-${vmNamePrefix}-${environment}-${namingCode}-${padLeft(i + 1, 3, '0')}'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
        deleteOption: 'Delete'
        caching: 'ReadWrite'
      }
    }
    osProfile: {
      computerName: '${take(vmNamePrefix, 10)}${padLeft(i + 1, 3, '0')}'
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: osType == 'Windows' ? {
        provisionVMAgent: true
        enableAutomaticUpdates: true
        patchSettings: contains(osVersion, 'win11') ? null : {
          patchMode: 'AutomaticByPlatform'
          automaticByPlatformSettings: {
            rebootSetting: 'IfRequired'
          }
          assessmentMode: 'AutomaticByPlatform'
        }
      } : null
      linuxConfiguration: osType == 'Linux' ? {
        disablePasswordAuthentication: false
        provisionVMAgent: true
        patchSettings: osVersion == 'ubuntu-2204' ? {
          patchMode: 'AutomaticByPlatform'
          automaticByPlatformSettings: {
            rebootSetting: 'IfRequired'
          }
          assessmentMode: 'AutomaticByPlatform'
        } : null
      } : null
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic[i].id
          properties: {
            deleteOption: 'Delete'
          }
        }
      ]
    }
    securityProfile: osType == 'Windows' ? {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    } : null
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}]

// ============================================================================
// VM EXTENSIONS - MONITORING AGENTS
// ============================================================================

// Azure Monitor Agent for Windows
resource amaWindows 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = [for i in range(0, vmCount): if (osType == 'Windows') {
  name: 'AzureMonitorWindowsAgent'
  parent: vm[i]
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Monitor'
    type: 'AzureMonitorWindowsAgent'
    typeHandlerVersion: '1.0'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
    settings: {
      workspaceId: reference(logAnalyticsWorkspaceId, '2023-09-01').customerId
    }
    protectedSettings: {
      workspaceKey: listKeys(logAnalyticsWorkspaceId, '2023-09-01').primarySharedKey
    }
  }
}]

// Azure Monitor Agent for Linux
resource amaLinux 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = [for i in range(0, vmCount): if (osType == 'Linux' && !contains(osVersion, 'kali')) {
  name: 'AzureMonitorLinuxAgent'
  parent: vm[i]
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Monitor'
    type: 'AzureMonitorLinuxAgent'
    typeHandlerVersion: '1.0'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
    settings: {
      workspaceId: reference(logAnalyticsWorkspaceId, '2023-09-01').customerId
    }
    protectedSettings: {
      workspaceKey: listKeys(logAnalyticsWorkspaceId, '2023-09-01').primarySharedKey
    }
  }
}]

// Dependency Agent for Windows (required for Sentinel VM Insights)
resource dependencyWindows 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = [for i in range(0, vmCount): if (osType == 'Windows') {
  name: 'DependencyAgentWindows'
  parent: vm[i]
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Monitoring.DependencyAgent'
    type: 'DependencyAgentWindows'
    typeHandlerVersion: '9.10'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
  }
  dependsOn: [
    amaWindows[i]
  ]
}]

// Dependency Agent for Linux (required for Sentinel VM Insights)
resource dependencyLinux 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = [for i in range(0, vmCount): if (osType == 'Linux' && !contains(osVersion, 'kali')) {
  name: 'DependencyAgentLinux'
  parent: vm[i]
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Monitoring.DependencyAgent'
    type: 'DependencyAgentLinux'
    typeHandlerVersion: '9.10'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
  }
  dependsOn: [
    amaLinux[i]
  ]
}]

// ============================================================================
// OUTPUTS
// ============================================================================

output vmIds array = [for i in range(0, vmCount): vm[i].id]
output vmNames array = [for i in range(0, vmCount): vm[i].name]
output nicIds array = [for i in range(0, vmCount): nic[i].id]
output privateIPs array = [for i in range(0, vmCount): nic[i].properties.ipConfigurations[0].properties.privateIPAddress]
