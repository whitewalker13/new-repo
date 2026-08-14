# Terraform Microsoft Foundry Accelerator

This accelerator provides reusable Terraform modules for deploying Microsoft
Foundry Standard Agent environments with private networking, customer-owned data
services, managed identities, role assignments, model deployments, projects,
connections, and capability hosts.

The solution is inspired by Microsoft Foundry Terraform sample
[15b: private network Standard Agent setup with BYO VNet](https://github.com/microsoft-foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-terraform/15b-private-network-standard-agent-setup-byovnet).
It follows the same core 15b private-network architecture while reorganizing its
resources into reusable modules and independent customer use-case folders.

It is designed for deployments where Foundry resources and dependent services
are kept in different Terraform folders and state files.

## What this approach solves for customers

Some deployments keep the base Foundry infrastructure in one folder while
Storage, Cosmos DB, AI Search, and project capability resources are deployed
from separate folders. Each folder has its own Terraform configuration and can
have its own state.

The reusable modules allow those folders to create only the resources they need
and reference resources created by the other folders through Azure resource IDs
or data lookups. This avoids requiring the complete Foundry environment to be
declared and deployed from one Terraform folder.

The folder separation is optional. The same modules can also be composed in one
folder when a single Terraform deployment is preferred.

## Module approach

The accelerator separates Foundry responsibilities into reusable modules instead
of treating the Microsoft sample as one indivisible deployment.

The module responsibilities include:

- Foundry account creation and account-level configuration;
- Foundry project creation and project diagnostics;
- model deployment and Responsible AI policy management;
- account-level and project-level connections;
- Foundry account private endpoints and Private DNS integration;
- account and project capability hosts for Standard Agent;
- Azure RBAC, Cosmos DB data-plane RBAC, propagation waits, and Storage ABAC.

A base infrastructure folder can contain the Foundry account, network, DNS,
project, and model deployments. Separate folders can contain the Storage,
Cosmos DB, or AI Search resources, connections, and required RBAC. The project
capability can be enabled from another folder after its dependencies are ready.

No folder needs to manage a resource already owned by another Terraform state.
Cross-folder composition uses stable Azure resource identifiers and data lookups,
which avoids direct dependency on another folder's internal Terraform addresses.

## Repository structure

The reusable modules are separated by Foundry responsibility so each folder can
call only the capabilities it requires.

| Module path | Responsibility |
|---|---|
| [`modules/account_connection`](modules/account_connection) | Foundry account-level connections to shared services. |
| [`modules/capability_host`](modules/capability_host) | Account and project capability hosts, prerequisite RBAC, propagation waits, and post-host data-plane access. |
| [`modules/deployment`](modules/deployment) | Model deployments associated with an existing Foundry account. |
| [`modules/private_endpoint`](modules/private_endpoint) | Foundry account private endpoint and Private DNS zone association. |
| [`modules/project`](modules/project) | Foundry projects, managed identity, and diagnostic settings. |
| [`modules/project_connection`](modules/project_connection) | Project-level connections to customer-owned services. |
| [`modules/rai_policy`](modules/rai_policy) | Responsible AI policies and content filters. |
| [`modules/rbac`](modules/rbac) | Azure role assignments and propagation controls. |

The Contoso implementation demonstrates this folder separation without requiring
every deployment to use the same split.

| Use-case folder | Responsibility |
|---|---|
| [`examples/contoso/01-base-infra`](examples/contoso/01-base-infra) | Shared network, Private DNS, Foundry account, project, model deployment, and Foundry private endpoint. |
| [`examples/contoso/02-storage-connection`](examples/contoso/02-storage-connection) | Customer Storage account, private connectivity, Foundry connection, and required RBAC. |
| [`examples/contoso/03-cosmos-connection`](examples/contoso/03-cosmos-connection) | Customer Cosmos DB account, private connectivity, Foundry connection, and required RBAC. |
| [`examples/contoso/04-aisearch-connection`](examples/contoso/04-aisearch-connection) | Customer AI Search service, private connectivity, Foundry connection, and required RBAC. |
| [`examples/contoso/05-project-capability`](examples/contoso/05-project-capability) | Project capability host and phased project-identity RBAC. |
| [`examples/contoso/06-function-tool`](examples/contoso/06-function-tool) | VNet-integrated Durable Function calling a private Foundry agent. |
| [`examples/contoso/07-private-mcp-tool`](examples/contoso/07-private-mcp-tool) | Foundry agent calling a private MCP server in an internal Container Apps environment. |

## Microsoft architecture foundation

The secure Standard Agent foundation is inspired by and based on Microsoft Foundry
Terraform sample
[15b: private network Standard Agent setup with BYO VNet](https://github.com/microsoft-foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-terraform/15b-private-network-standard-agent-setup-byovnet).

The accelerator uses the same core resource topology and private communication
model as sample 15b: a customer-provided VNet, a dedicated agent subnet delegated
to `Microsoft.App/environments`, a nondelegated private endpoint subnet, linked
Private DNS zones, managed identities, and customer-owned Storage, Cosmos DB,
and AI Search services. It retains those Microsoft architecture requirements
while making the account, project, deployment, connection, capability-host,
private-endpoint, and RBAC concerns independently reusable.

## 15b private-network architecture

The architecture below follows the same private-network pattern used by Microsoft
Terraform sample 15b. It keeps the Foundry account and its dependent services off
the public data path. The Foundry account uses a private endpoint, and Storage,
Cosmos DB, and AI Search use their own private endpoints. Private DNS zones
resolve each service endpoint to private IP addresses inside the customer VNet.

```text
┌─────────────────────────────────────────────────────────────────────┐
│ Secure access (VPN Gateway / ExpressRoute / Azure Bastion)          │
└──────────────────────────────────┬──────────────────────────────────┘
								   │
					┌──────────────▼───────────────┐
					│ Microsoft Foundry Account    │
					│ publicNetworkAccess: Disabled│
					│                              │
					│  ┌────────────────────────┐  │
					│  │ Foundry Project        │  │
					│  │ Agent Workspace        │  │
					│  └───────────┬────────────┘  │
					└──────────────┼───────────────┘
								   │ Subnet delegation
					┌──────────────▼───────────────┐
					│ BYO Virtual Network          │
					│ 10.20.0.0/16                 │
					│                              │
					│  ┌────────────────────────┐  │
					│  │ Foundry Agent Subnet   │  │
					│  │ 10.20.0.0/24           │  │  ◄── Delegated to
					│  │ Microsoft.App/envs     │  │      Microsoft.App/environments
					│  └────────────────────────┘  │
					│                              │
					│  ┌────────────────────────┐  │
					│  │ Private Endpoint Subnet│  │
					│  │ 10.20.1.0/24           │  │
					│  │                        │  │
					│  │ ┌────────┐ ┌────────┐  │  │
					│  │ │Storage │ │Cosmos  │  │  │  ◄── Private endpoints
					│  │ └────────┘ └────────┘  │  │      with no public access
					│  │ ┌────────┐ ┌────────┐  │  │
					│  │ │Search  │ │Foundry │  │  │
					│  │ └────────┘ └────────┘  │  │
					│  └────────────────────────┘  │
					│                              │
					│ Template 19 tool subnets       │
					│                              │
					│  ┌────────────────────────┐  │
					│  │ Functions Integration  │  │
					│  │ 10.20.2.0/24           │  │  ◄── Delegate to
					│  │ Azure Functions tools  │  │      Microsoft.App/environments
					│  └────────────────────────┘  │
					│                              │
					│  ┌────────────────────────┐  │
					│  │ MCP / Container Apps   │  │
					│  │ 10.20.4.0/24           │  │  ◄── Delegate as required
					│  │ MCP, OpenAPI, A2A      │  │      Microsoft.App/environments
					│  └────────────────────────┘  │
					└──────────────────────────────┘
```

The architecture uses two core subnet purposes:

| Subnet | Purpose |
|---|---|
| Foundry agent subnet | Dedicated to the Standard Agent runtime and delegated to `Microsoft.App/environments`. |
| Private endpoint subnet | Nondelegated subnet containing the Foundry, Storage, Cosmos DB, and AI Search private endpoints. |

The base-infrastructure stack creates `10.20.2.0/24` for the Flex Consumption
Function integration example and `10.20.4.0/24` for the internal Container Apps
MCP example. Both are delegated to `Microsoft.App/environments` for the selected
hosting plans. Tool workloads remain in their own Terraform roots and look up
the shared subnets by name.

The Foundry account, project identity, and capability host communicate with the
customer-owned data services over private endpoints using managed identity and
least-privilege RBAC.

## Private access for creating agents

When public network access is disabled, the Foundry portal can still display its
management interface from a public browser session, but agent creation and other
project data-plane operations must reach the private Foundry endpoint. The
operator's browser therefore needs network access to the VNet and must resolve
the Foundry endpoint through the linked Private DNS zones.

Customers should provide one of the following access paths:

- a Windows or Linux management VM in the VNet, accessed through Azure Bastion;
- a workstation connected to the VNet through Point-to-Site or Site-to-Site VPN;
- Azure Virtual Desktop or another managed workstation with routed VNet access;
- an equivalent private or peered network path with working Private DNS.

A management VM must use a separate management subnet. It must not be placed in
the delegated Foundry agent subnet or in the private endpoint subnet. The VM does
not host the Foundry agent; it provides an authorized browser and administration
path from which the private Foundry project endpoint can be reached.

Before creating an agent, confirm that the Foundry private endpoint connection
is approved, the required Private DNS zones are linked to the VNet, and the
Foundry service host names resolve to private IP addresses from the selected
management environment.

## Template 19 and private tools

Customers that extend the Standard Agent environment with private tools should
follow Microsoft Foundry sample
[19: private network agent setup with tools](https://github.com/microsoft-foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-terraform/19-private-network-agent-setup-with-tools)
and the official
[Microsoft Foundry virtual network guidance](https://learn.microsoft.com/en-us/azure/ai-foundry/agents/how-to/virtual-networks).

Template 19 workloads require an additional subnet for the tool runtime. Tool
workloads must not be deployed into the Foundry agent subnet. The new subnet
must use the delegation required by the selected hosting service, while private
endpoints remain in a separate nondelegated private endpoint subnet.

A Container Apps based tool requires its own subnet delegated to
`Microsoft.App/environments`. An Azure Functions workload must follow the subnet,
hosting-plan, private-endpoint, and DNS requirements in the Microsoft guidance
for the selected Functions plan.

The tool workload can remain in its own folder and state so that it can be
deployed or removed without changing the shared Foundry foundation.

## References

- [Microsoft Foundry sample 15b](https://github.com/microsoft-foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-terraform/15b-private-network-standard-agent-setup-byovnet)
- [Microsoft Foundry sample 19](https://github.com/microsoft-foundry/foundry-samples/tree/main/infrastructure/infrastructure-setup-terraform/19-private-network-agent-setup-with-tools)
- [Microsoft Foundry virtual network guidance](https://learn.microsoft.com/en-us/azure/ai-foundry/agents/how-to/virtual-networks)
- [Microsoft Foundry RBAC guidance](https://learn.microsoft.com/en-us/azure/ai-foundry/concepts/rbac-azure-ai-foundry?pivots=fdp-project)