variable "subscription_id" {
	description = "Azure subscription ID used by the providers."
	type        = string
}

variable "location" {
	description = "Azure region for the private MCP resources."
	type        = string
}

variable "resource_group_name" {
	description = "Existing stack-01 resource group name."
	type        = string
}

variable "vnet_name" {
	description = "Existing stack-01 virtual network name."
	type        = string
}

variable "mcp_subnet_name" {
	description = "Existing stack-01 subnet dedicated to the internal Container Apps environment."
	type        = string
}

variable "foundry_account_name" {
	description = "Existing Microsoft Foundry account name."
	type        = string
}

variable "foundry_project_name" {
	description = "Existing Microsoft Foundry project name."
	type        = string
}

variable "foundry_project_endpoint" {
	description = "Microsoft Foundry project endpoint used by the proof clients."
	type        = string
}

variable "foundry_model_deployment_name" {
	description = "Model deployment used by the MCP proof agent."
	type        = string
}

variable "foundry_agent_name" {
	description = "Name of the Foundry prompt agent configured with the MCP tool."
	type        = string
}

variable "monitoring" {
	description = "Log Analytics configuration for the private MCP environment."
	type = object({
		workspace_name    = string
		sku               = string
		retention_in_days = number
	})
}

variable "container_registry" {
	description = "Azure Container Registry configuration."
	type = object({
		name                          = string
		sku                           = string
		admin_enabled                 = bool
		public_network_access_enabled = bool
		pull_role_name                = string
		build_output                  = string
	})
}

variable "container_app_environment" {
	description = "Internal Container Apps environment and private DNS configuration."
	type = object({
		name                           = string
		internal_load_balancer_enabled = bool
		dns_link_name                  = string
		dns_record_name                = string
		dns_ttl                        = number
		dns_registration_enabled       = bool
	})
}

variable "container_app" {
	description = "Private MCP Container App runtime configuration."
	type = object({
		name                     = string
		revision_mode            = string
		identity_type            = string
		registry_identity        = string
		min_replicas             = number
		max_replicas             = number
		container_name           = string
		image_name               = string
		image_tag                = string
		cpu                      = number
		memory                   = string
		name_environment_variable = string
		ingress_external_enabled = bool
		ingress_target_port      = number
		ingress_transport        = string
		traffic_weight_percentage = number
	})
}

variable "tags" {
	description = "Tags applied to resources that support them."
	type        = map(string)
}
