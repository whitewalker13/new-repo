output "mcp_subnet_id" {
	description = "Existing base-infra subnet used by the private MCP environment."
	value       = data.azurerm_subnet.mcp.id
}

output "container_registry_name" {
	description = "Container registry containing the MCP proof image."
	value       = azurerm_container_registry.mcp.name
}

output "container_app_principal_id" {
	description = "System-assigned managed identity principal ID of the MCP Container App."
	value       = azurerm_container_app.mcp.identity[0].principal_id
}

output "container_app_environment_default_domain" {
	description = "Internal Container Apps environment default domain."
	value       = azurerm_container_app_environment.mcp.default_domain
}

output "container_app_environment_static_ip" {
	description = "Internal load balancer IP for the MCP Container Apps environment."
	value       = azurerm_container_app_environment.mcp.static_ip_address
}

output "mcp_server_fqdn" {
	description = "Private FQDN of the MCP Container App."
	value       = azurerm_container_app.mcp.latest_revision_fqdn
}

output "mcp_server_url" {
	description = "Private Streamable HTTP MCP endpoint used by Foundry."
	value       = "https://${azurerm_container_app.mcp.latest_revision_fqdn}/mcp"
}

output "foundry_project_endpoint" {
	description = "Foundry project endpoint used by the proof clients."
	value       = var.foundry_project_endpoint
}

output "foundry_model_deployment_name" {
	description = "Model deployment used by the MCP proof agent."
	value       = var.foundry_model_deployment_name
}

output "foundry_agent_name" {
	description = "Foundry MCP proof agent name."
	value       = var.foundry_agent_name
}
