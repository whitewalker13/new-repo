# Stack 01: Base infrastructure

## Purpose

This is the foundation stack. It creates the network and Microsoft Foundry
resources that the other five stacks look up by name. Apply it before any other
Contoso stack.

## What this stack creates

| Terraform block | What it creates |
|---|---|
| AzureRM resources in `main.tf` | Resource group, VNet, Foundry agent subnet, Function App integration subnet, private MCP subnet, private endpoint subnet, eight Private DNS zones, and VNet links for every zone. |
| `module.foundry_account` | Microsoft Foundry account with a system-assigned identity, private network access, and injection into the agent subnet. |
| `module.foundry_project` | Foundry project with a system-assigned identity. |
| `module.foundry_rai` | Responsible AI policy used by the model deployments. |
| `module.foundry_deployment` | The configured `gpt-5` and `gpt-5-mini` model deployments. |
| `module.foundry_private_endpoint` | Private endpoint for the Foundry account and associations with the Foundry Private DNS zones. |
| `module.foundry_rbac` | Optional Azure role assignments when `role_assignments` is populated. It is empty in the supplied configuration. |

## Network layout

- VNet: `10.20.0.0/16`
- Foundry agent subnet: `10.20.0.0/24`, delegated to
  `Microsoft.App/environments`
- Function App integration subnet: `10.20.2.0/24`, delegated to
  `Microsoft.App/environments`
- Private MCP subnet: `10.20.4.0/24`, delegated to
  `Microsoft.App/environments`
- Private endpoint subnet: `10.20.1.0/24`
- Private DNS zones: Foundry Cognitive Services, OpenAI, AI Services, Storage
  Blob, Queue, and Table, Cosmos DB SQL, and Azure AI Search

The Foundry account has public network access disabled. The account private
endpoint and linked Private DNS zones provide the private data path. A VM,
VPN-connected workstation, Azure Virtual Desktop, or equivalent routed private
access is required to create and use agents through the Foundry portal.

## How the resources are connected

The project, RAI policy, and model deployments reference the Foundry account by
the `main` account key. Terraform resolves the real account resource ID and
passes it to the individual modules. The model deployments wait for the RAI
policy. Injecting the account into the agent subnet allows Azure to create the
default account capability host required by Standard Agent.

## Configuration to review

Update `terraform.tfvars` before applying this stack. Review the subscription,
region, resource names, VNet and subnet address ranges, Foundry account and
project settings, model names and versions, RAI filters, Private DNS zones, and
private endpoint configuration.

## Outputs

This stack exposes the resource group and location, subnet IDs, Private DNS zone
IDs, Foundry account and project IDs, managed identity principal IDs, project
internal IDs, and model deployment IDs. The other stacks do not read this state;
they find the deployed resources directly in Azure using the configured names.

## Deployment order

Apply this stack first. After it succeeds, stacks 02, 03, 04, 06, and 07 can be
applied independently or in parallel. Apply stack 05 only after all three
connection stacks are complete.

For teardown, destroy stacks 05, 06, and 07 first, then stacks 02 through 04, and
destroy this stack last. The project capability host, Function subnet
integration, MCP Container Apps environment, and dependent private endpoints
must be removed before the Foundry account and VNet can be deleted.
