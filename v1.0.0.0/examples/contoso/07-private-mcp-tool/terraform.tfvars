subscription_id = "a18c23c6-0e0b-4211-a429-a563c1c91ebb"
location        = "southeastasia"

resource_group_name = "contoso-rg-base-infra"
vnet_name           = "contoso-vnet"
mcp_subnet_name     = "contoso-snet-mcp"

foundry_account_name            = "contoso-aifoundry"
foundry_project_name            = "contoso-proj-01"
foundry_project_endpoint        = "https://contoso-aifoundry.services.ai.azure.com/api/projects/contoso-proj-01"
foundry_model_deployment_name   = "gpt-5-mini"
foundry_agent_name              = "contoso-private-mcp-proof-agent"

monitoring = {
	workspace_name    = "contoso-law-private-mcp"
	sku               = "PerGB2018"
	retention_in_days = 30
}

# ACR names must be globally unique and contain only lowercase alphanumeric characters.
container_registry = {
	name                          = "contosoprivatemcpacr"
	sku                           = "Standard"
	admin_enabled                 = false
	public_network_access_enabled = true
	pull_role_name                = "AcrPull"
	build_output                  = "none"
}

container_app_environment = {
	name                           = "contoso-mcp-env"
	internal_load_balancer_enabled = true
	dns_link_name                  = "mcp-container-apps-link"
	dns_record_name                = "*"
	dns_ttl                        = 60
	dns_registration_enabled       = false
}

container_app = {
	name                      = "contoso-private-mcp"
	revision_mode             = "Single"
	identity_type             = "SystemAssigned"
	registry_identity         = "system"
	min_replicas              = 1
	max_replicas              = 1
	container_name            = "mcp"
	image_name                = "private-mcp-proof"
	image_tag                 = "1.0.0"
	cpu                       = 0.5
	memory                    = "1Gi"
	name_environment_variable = "CONTAINER_APP_NAME"
	ingress_external_enabled  = true
	ingress_target_port       = 8000
	ingress_transport         = "auto"
	traffic_weight_percentage = 100
}

tags = {
	environment = "dev"
	workload    = "ai-foundry-private-mcp"
	example     = "contoso"
}
