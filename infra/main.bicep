// ============================================================================
// Azure Data Platform - Infrastructure (Step 1)
// Provisions: Resource Group resources, ADLS Gen2, Key Vault, Data Factory
// Usage: az deployment group create --resource-group <rg-name> --template-file main.bicep --parameters main.bicepparam
// ============================================================================

@description('Azure region for all resources')
param location string = resourceGroup().location

@description('Environment prefix (dev, staging, prod)')
@allowed(['dev', 'staging', 'prod'])
param env string = 'dev'

@description('Project name used in resource naming')
param projectName string = 'dataplatform'

// Naming convention - storage names must be globally unique, so we append a hash
var suffix = '${projectName}-${env}'
var uniqueSuffix = uniqueString(resourceGroup().id)
var storageAccountName = toLower('st${take(replace(suffix, '-', ''), 14)}${take(uniqueSuffix, 6)}')
var dataLakeName = toLower('adls${take(replace(suffix, '-', ''), 12)}${take(uniqueSuffix, 6)}')
var keyVaultName = 'kv-${take(replace(suffix, '-', ''), 14)}${take(uniqueSuffix, 6)}'
var dataFactoryName = 'adf-${suffix}-${take(uniqueSuffix, 6)}'

// ============================================================================
// Azure Data Lake Storage Gen2 (medallion architecture: bronze/silver/gold)
// ============================================================================
resource dataLake 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: dataLakeName
  location: location
  sku: { name: 'Standard_LRS' }
  kind: 'StorageV2'
  properties: {
    isHnsEnabled: true // This enables Data Lake Storage Gen2 (hierarchical namespace)
    minimumTlsVersion: 'TLS1_2'
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
  }
}

resource blobServices 'Microsoft.Storage/storageAccounts/blobServices@2023-01-01' = {
  parent: dataLake
  name: 'default'
}

// Bronze layer - raw ingested data
resource bronzeContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: blobServices
  name: 'bronze'
}

// Silver layer - cleaned/transformed data
resource silverContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: blobServices
  name: 'silver'
}

// Gold layer - business-ready aggregated data
resource goldContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: blobServices
  name: 'gold'
}

// ============================================================================
// Landing Zone Storage Account (source data lands here before ADF picks it up)
// ============================================================================
resource landingStorage 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  sku: { name: 'Standard_LRS' }
  kind: 'StorageV2'
  properties: {
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
  }
}

resource landingBlobServices 'Microsoft.Storage/storageAccounts/blobServices@2023-01-01' = {
  parent: landingStorage
  name: 'default'
}

resource landingContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: landingBlobServices
  name: 'landing'
}

// ============================================================================
// Azure Key Vault (store connection strings, secrets)
// ============================================================================
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: location
  properties: {
    sku: { family: 'A', name: 'standard' }
    tenantId: subscription().tenantId
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
  }
}

// ============================================================================
// Azure Data Factory
// ============================================================================
resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: dataFactoryName
  location: location
  identity: { type: 'SystemAssigned' }
}

// ============================================================================
// Role Assignments: Give ADF Managed Identity access to storage
// ============================================================================
// Storage Blob Data Contributor role on Data Lake
resource adfDataLakeRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(dataLake.id, dataFactory.id, 'StorageBlobDataContributor')
  scope: dataLake
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
    principalId: dataFactory.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Storage Blob Data Reader role on Landing Storage
resource adfLandingRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(landingStorage.id, dataFactory.id, 'StorageBlobDataReader')
  scope: landingStorage
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '2a2b9908-6ea1-4ae2-8e65-a410df84e7d1')
    principalId: dataFactory.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Key Vault Secrets User role for ADF
resource adfKeyVaultRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, dataFactory.id, 'KeyVaultSecretsUser')
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
    principalId: dataFactory.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// ============================================================================
// Outputs
// ============================================================================
output dataLakeAccountName string = dataLake.name
output landingStorageAccountName string = landingStorage.name
output dataFactoryName string = dataFactory.name
output keyVaultName string = keyVault.name
output dataFactoryPrincipalId string = dataFactory.identity.principalId
