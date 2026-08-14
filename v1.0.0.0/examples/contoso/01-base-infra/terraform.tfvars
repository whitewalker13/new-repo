###############################################################################
## Stack 01 - base-infra values
## Apply with: terraform apply
###############################################################################

subscription_id = "a18c23c6-0e0b-4211-a429-a563c1c91ebb"
location        = "southeastasia"

tags = {
  environment = "dev"
  workload    = "ai-foundry-standard-agent"
  example     = "contoso"
}

##############################
## Foundation (own resource blocks)
##############################
resource_group_name = "contoso-rg-base-infra"

virtual_network = {
  name          = "contoso-vnet"
  address_space = ["10.20.0.0/16"]
}

subnets = {
  agent = {
    name                    = "contoso-snet-agent"
    address_prefix          = "10.20.0.0/24"
    delegation_name         = "agent-delegation"
    service_delegation_name = "Microsoft.App/environments"
    delegation_actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
  }
  function = {
    name                    = "contoso-snet-function"
    address_prefix          = "10.20.2.0/24"
    delegation_name         = "function-delegation"
    service_delegation_name = "Microsoft.App/environments"
    delegation_actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
  }
  mcp = {
    name                    = "contoso-snet-mcp"
    address_prefix          = "10.20.4.0/24"
    delegation_name         = "mcp-delegation"
    service_delegation_name = "Microsoft.App/environments"
    delegation_actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
  }
  pe = {
    name           = "contoso-snet-pe"
    address_prefix = "10.20.1.0/24"
  }
}

private_dns_zones = {
  cognitive_services = "privatelink.cognitiveservices.azure.com"
  open_ai            = "privatelink.openai.azure.com"
  ai_services        = "privatelink.services.ai.azure.com"
  blob               = "privatelink.blob.core.windows.net"
  queue              = "privatelink.queue.core.windows.net"
  table              = "privatelink.table.core.windows.net"
  cosmos_sql         = "privatelink.documents.azure.com"
  search             = "privatelink.search.windows.net"
}

##############################
## AI Foundry account
##############################
ai_foundry_accounts = {
  main = {
    name                   = "contoso-aifoundry"
    sku_name               = "S0"
    identity_type          = "SystemAssigned"
    disableLocalAuth       = true
    allowProjectManagement = true
    customSubDomainName    = "contoso-aifoundry"
    publicNetworkAccess    = "Disabled"

    network_acls = {
      bypass         = "AzureServices"
      default_action = "Deny"
    }
  }
}

##############################
## AI Foundry project (links to the account via account_key)
##############################
ai_foundry_projects = {
  chat = {
    name          = "contoso-proj-01"
    account_key   = "main"
    sku_name      = "S0"
    displayName   = "contoso-proj-01"
    description   = "Contoso Standard Agent project"
    identity_type = "SystemAssigned"
  }
}

##############################
## Model deployments — gpt-5 and gpt-5-mini
##############################
ai_foundry_deployments = {
  gpt5 = {
    name            = "gpt-5"
    account_key     = "main"
    sku_name        = "GlobalStandard"
    capacity        = 10
    model_format    = "OpenAI"
    model_name      = "gpt-5"
    model_version   = "2025-08-07"
    rai_policy_name = "contoso-rai-policy"
  }
  gpt5mini = {
    name            = "gpt-5-mini"
    account_key     = "main"
    sku_name        = "GlobalStandard"
    capacity        = 10
    model_format    = "OpenAI"
    model_name      = "gpt-5-mini"
    model_version   = "2025-08-07"
    rai_policy_name = "contoso-rai-policy"
  }
}

##############################
## Responsible AI policy (links to the account via account_key)
##############################
ai_foundry_rai_policy = {
  default = {
    name             = "contoso-rai-policy"
    account_key      = "main"
    base_policy_name = "Microsoft.DefaultV2"
    mode             = "Default"
    content_filters = [
      { name = "Hate", source = "Prompt", severity_threshold = "Medium" },
      { name = "Hate", source = "Completion", severity_threshold = "Medium" },
      { name = "Sexual", source = "Prompt", severity_threshold = "Medium" },
      { name = "Sexual", source = "Completion", severity_threshold = "Medium" },
      { name = "Violence", source = "Prompt", severity_threshold = "Medium" },
      { name = "Violence", source = "Completion", severity_threshold = "Medium" },
      { name = "Selfharm", source = "Prompt", severity_threshold = "Medium" },
      { name = "Selfharm", source = "Completion", severity_threshold = "Medium" },
    ]
  }
}

##############################
## Foundry account private endpoint
## dns_zone_keys reference keys in private_dns_zones above.
##############################
private_endpoint_config = {
  name              = "contoso-foundry-pe"
  account_key       = "main"
  subresource_names = ["account"]
  dns_zone_keys     = ["cognitive_services", "open_ai", "ai_services"]
}

##############################
## RBAC (optional — leave empty in base-infra)
##############################
role_assignments = {}
