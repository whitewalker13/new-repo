##############################
## Stack 01 - base-infra inputs
## All values are supplied in terraform.tfvars.
##############################

variable "subscription_id" {
  description = "Azure subscription ID used by the azurerm and azapi providers."
  type        = string
}

variable "location" {
  description = "Azure region for every resource in this stack."
  type        = string
}

variable "tags" {
  description = "Tags applied to resources that support them."
  type        = map(string)
  default     = {}
}

##############################
## Foundation resources (own resource blocks)
##############################
variable "resource_group_name" {
  description = "Name of the resource group to create."
  type        = string
}

variable "virtual_network" {
  description = "Virtual network to create."
  type = object({
    name          = string
    address_space = list(string)
  })
}

variable "subnets" {
  description = "Agent, Function App integration, private MCP, and private-endpoint subnets."
  type = object({
    agent = object({
      name                    = string
      address_prefix          = string
      delegation_name         = string
      service_delegation_name = string
      delegation_actions      = list(string)
    })
    function = object({
      name                    = string
      address_prefix          = string
      delegation_name         = string
      service_delegation_name = string
      delegation_actions      = list(string)
    })
    mcp = object({
      name                    = string
      address_prefix          = string
      delegation_name         = string
      service_delegation_name = string
      delegation_actions      = list(string)
    })
    pe = object({
      name           = string
      address_prefix = string
    })
  })
}

variable "private_dns_zones" {
  description = "Map of DNS zone key => zone name to create and link to the VNet."
  type        = map(string)
}

##############################
## AI Foundry (module inputs — object schema enforced by the module)
##############################
variable "ai_foundry_accounts" {
  description = "AI Foundry account(s). parent_id/location/network_injections are injected in main.tf."
  type        = any
}

variable "ai_foundry_projects" {
  description = "AI Foundry project(s). Linked to the account via account_key."
  type        = any
  default     = {}
}

variable "ai_foundry_deployments" {
  description = "Model deployment(s). Linked to the account via account_key."
  type        = any
  default     = {}
}

variable "ai_foundry_rai_policy" {
  description = "Responsible AI policy(ies). Linked to the account via account_key."
  type        = any
  default     = {}
}

variable "private_endpoint_config" {
  description = "Foundry account private endpoint. subnet_id/resource_group_name/dns_zone_ids are injected in main.tf from dns_zone_keys."
  type        = any
  default     = null
}

variable "role_assignments" {
  description = "Account-identity role assignments for the RBAC module (optional)."
  type        = any
  default     = {}
}
