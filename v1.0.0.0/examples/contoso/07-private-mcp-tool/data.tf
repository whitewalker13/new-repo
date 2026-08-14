# Existing stack-01 resources are discovered directly from Azure.
data "azurerm_resource_group" "base" {
	name = var.resource_group_name
}

data "azurerm_virtual_network" "base" {
	name                = var.vnet_name
	resource_group_name = var.resource_group_name
}

data "azurerm_subnet" "mcp" {
	name                 = var.mcp_subnet_name
	virtual_network_name = var.vnet_name
	resource_group_name  = var.resource_group_name
}

data "azapi_resource" "foundry_account" {
	type      = "Microsoft.CognitiveServices/accounts@2025-06-01"
	name      = var.foundry_account_name
	parent_id = data.azurerm_resource_group.base.id
}

data "azapi_resource" "foundry_project" {
	type      = "Microsoft.CognitiveServices/accounts/projects@2025-06-01"
	name      = var.foundry_project_name
	parent_id = data.azapi_resource.foundry_account.id
}
