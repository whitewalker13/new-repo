###############################################################################
## Contoso example — Stack 01: base-infra
##
## Foundation resources (RG, VNet, subnets, Private DNS) are declared as their
## own resource blocks. AI Foundry is composed from separate module blocks:
## account, project, deployment, RAI policy, private endpoint, and RBAC.
## All values come from terraform.tfvars; main.tf only injects runtime IDs
## (resource group, subnet, account) into the module inputs.
###############################################################################

##############################
## Resource group
##############################
resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

##############################
## Virtual network + subnets
##############################
resource "azurerm_virtual_network" "this" {
  name                = var.virtual_network.name
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name
  address_space       = var.virtual_network.address_space
  tags                = var.tags
}

# Agent subnet — delegated to Microsoft.App/environments for Standard Agent compute.
resource "azurerm_subnet" "agent" {
  name                 = var.subnets.agent.name
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnets.agent.address_prefix]

  delegation {
    name = var.subnets.agent.delegation_name
    service_delegation {
      name    = var.subnets.agent.service_delegation_name
      actions = var.subnets.agent.delegation_actions
    }
  }
}

# Function App integration subnet — delegated for Flex Consumption networking.
resource "azurerm_subnet" "function" {
  name                 = var.subnets.function.name
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnets.function.address_prefix]

  delegation {
    name = var.subnets.function.delegation_name
    service_delegation {
      name    = var.subnets.function.service_delegation_name
      actions = var.subnets.function.delegation_actions
    }
  }
}

# Private MCP subnet — dedicated to an internal Container Apps environment.
resource "azurerm_subnet" "mcp" {
  name                 = var.subnets.mcp.name
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnets.mcp.address_prefix]

  delegation {
    name = var.subnets.mcp.delegation_name
    service_delegation {
      name    = var.subnets.mcp.service_delegation_name
      actions = var.subnets.mcp.delegation_actions
    }
  }
}

# Private-endpoint subnet.
resource "azurerm_subnet" "pe" {
  name                 = var.subnets.pe.name
  resource_group_name  = azurerm_resource_group.this.name
  virtual_network_name = azurerm_virtual_network.this.name
  address_prefixes     = [var.subnets.pe.address_prefix]
}

##############################
## Private DNS zones + VNet links
##############################
resource "azurerm_private_dns_zone" "this" {
  for_each = var.private_dns_zones

  name                = each.value
  resource_group_name = azurerm_resource_group.this.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = var.private_dns_zones

  name                  = "${each.key}-link"
  resource_group_name   = azurerm_resource_group.this.name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.key].name
  virtual_network_id    = azurerm_virtual_network.this.id
  registration_enabled  = false
  tags                  = var.tags
}

###############################################################################
## AI Foundry — one module block per concern
###############################################################################

# 1) Account (created by the root module; parent RG / subnet injected here)
module "foundry_account" {
  source = "../../.."

  tags = var.tags

  ai_foundry_accounts = {
    for k, v in var.ai_foundry_accounts : k => merge(v, {
      parent_id = azurerm_resource_group.this.id
      location  = var.location
      network_injections = [{
        scenario      = "agent"
        subnet_arm_id = azurerm_subnet.agent.id
      }]
    })
  }
}

# 2) Project
module "foundry_project" {
  source = "../../../modules/project"

  account_ids = { main = module.foundry_account.ai_foundry_account_ids["main"] }

  ai_foundry_projects = {
    for k, v in var.ai_foundry_projects : k => merge(
      { parent_id = null, identity_id = null, diagnostic_settings = {} },
      v,
      { location = var.location }
    )
  }
}

# 3) Responsible AI policy
module "foundry_rai" {
  source = "../../../modules/rai_policy"

  account_ids = { main = module.foundry_account.ai_foundry_account_ids["main"] }

  ai_foundry_rai_policy = {
    for k, v in var.ai_foundry_rai_policy : k => merge({ cognitive_account_id = null }, v)
  }
}

# 4) Model deployment (references the RAI policy by name, so it applies after it)
module "foundry_deployment" {
  source = "../../../modules/deployment"

  account_ids = { main = module.foundry_account.ai_foundry_account_ids["main"] }

  ai_foundry_deployments = {
    for k, v in var.ai_foundry_deployments : k => merge({ parent_id = null }, v)
  }

  depends_on = [module.foundry_rai]
}

# 5) Private endpoint (subnet / RG / DNS zone ids injected here)
module "foundry_private_endpoint" {
  source = "../../../modules/private_endpoint"

  account_ids = { main = module.foundry_account.ai_foundry_account_ids["main"] }
  tags        = var.tags

  private_endpoint_config = var.private_endpoint_config == null ? null : merge(var.private_endpoint_config, {
    location            = var.location
    resource_group_name = azurerm_resource_group.this.name
    subnet_id           = azurerm_subnet.pe.id
    dns_zone_ids        = [for k in var.private_endpoint_config.dns_zone_keys : azurerm_private_dns_zone.this[k].id]
  })
}

# 6) RBAC (optional — no-op unless role_assignments is populated)
module "foundry_rbac" {
  source = "../../../modules/rbac"

  role_assignments = var.role_assignments
}
