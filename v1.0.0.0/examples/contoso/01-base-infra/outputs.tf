###############################################################################
## Outputs consumed by downstream stacks.
###############################################################################

output "subscription_id" {
  description = "Subscription ID (passed through)."
  value       = var.subscription_id
}

output "location" {
  description = "Azure region."
  value       = var.location
}

output "resource_group_name" {
  description = "Base-infra resource group name."
  value       = azurerm_resource_group.this.name
}

output "agent_subnet_id" {
  description = "Delegated agent subnet ID."
  value       = azurerm_subnet.agent.id
}

output "function_subnet_id" {
  description = "Delegated Function App integration subnet ID."
  value       = azurerm_subnet.function.id
}

output "mcp_subnet_id" {
  description = "Delegated private MCP Container Apps subnet ID."
  value       = azurerm_subnet.mcp.id
}

output "pe_subnet_id" {
  description = "Private-endpoint subnet ID."
  value       = azurerm_subnet.pe.id
}

output "private_dns_zone_ids" {
  description = "Map of Private DNS zone key => ID."
  value       = { for k, z in azurerm_private_dns_zone.this : k => z.id }
}

output "foundry_account_ids" {
  description = "Map of account key => AI Foundry account ARM ID."
  value       = module.foundry_account.ai_foundry_account_ids
}

output "foundry_account_principal_ids" {
  description = "Map of account key => account managed-identity principal (object) ID."
  value       = module.foundry_account.ai_foundry_account_principal_ids
}

output "foundry_project_ids" {
  description = "Map of project key => AI Foundry project ARM ID."
  value       = module.foundry_project.project_ids
}

output "foundry_project_principal_ids" {
  description = "Map of project key => project managed-identity principal (object) ID."
  value       = module.foundry_project.project_principal_ids
}

output "project_internal_ids" {
  description = "Map of project key => internalId (for ABAC conditions downstream)."
  value       = module.foundry_project.project_internal_ids
}

output "deployment_ids" {
  description = "Map of deployment key => model deployment ID."
  value       = module.foundry_deployment.deployment_ids
}

output "rai_policy_names" {
  description = "Map of RAI policy key => policy name."
  value       = module.foundry_rai.rai_policy_name
}
