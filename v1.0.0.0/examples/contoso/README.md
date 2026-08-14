# Contoso — segregated Standard Agent example

A runnable, end-to-end example that shows how to consume the
[AI Foundry accelerator](../../README.md) as **six independently deployable
stacks** instead of one monolithic `apply`. It models a fictional **Contoso**
deployment where the foundation and each dependent service are kept in separate
Terraform folders.

Each numbered folder is its **own root module** with its **own state**. They
compose through Azure data lookups — no folder re-plans another folder's
resources and no stack reads another stack's state.

```text
01-base-infra ──▶ 02-storage-connection ─┐
  ├────────▶ 03-cosmos-connection ───┼─▶ 05-project-capability
  ├────────▶ 04-aisearch-connection ─┘
  └────────▶ 06-function-tool
```

| Stack | Creates |
|-------|---------|
| [`01-base-infra`](01-base-infra) | Resource group, VNet, agent and private endpoint subnets, Private DNS zones, Foundry account, project, model deployment, and Foundry private endpoint. |
| [`02-storage-connection`](02-storage-connection) | Storage account, private endpoint, project connection, managed identity, and account-identity Storage RBAC. |
| [`03-cosmos-connection`](03-cosmos-connection) | Cosmos DB account, private endpoint, project connection, managed identity, and account-identity Cosmos RBAC. |
| [`04-aisearch-connection`](04-aisearch-connection) | AI Search service, private endpoint, project connection, managed identity, and account-identity Search RBAC. |
| [`05-project-capability`](05-project-capability) | Project prerequisite RBAC, project capability host, and post-capability-host Storage/Cosmos data-plane RBAC. |
| [`06-function-tool`](06-function-tool) | EP1 Python Durable Function, SAMI, private host Storage, monitoring, Foundry RBAC, and an HTTP-started agent orchestration demo. |

## What makes this "segregated"

- **Shared modules, narrow callers.** Each folder uses only the reusable modules
  or resource blocks needed for the resources it creates.
- **Cross-stack by Azure identity, not Terraform address.** Stacks 02-06 find
  existing resources by resource group and name, then derive IDs and managed
  identity principal IDs at runtime.
- **Independent folders and states.** A change to the AI Search connection can
  be applied from stack 04 without including the account, network, or Cosmos DB
  resources in the same Terraform state.

## Prerequisites

- Terraform `>= 1.9.0`, Azure CLI logged in (`az login`).
- A subscription with the Azure resource providers required by Microsoft
  Foundry, Storage, Cosmos DB, Azure AI Search, and networking registered.
- Permissions to create the resources and role assignments in each stack.

## Deploy order

Apply stack 01 first. Stacks 02, 03, 04, and 06 can then be applied independently
or in parallel. Apply stack 05 after stacks 02 through 04. Set `subscription_id`
in each `terraform.tfvars` before applying. Stack 06 also requires Azure
Functions Core Tools to create its demo agent and publish Python source after
Terraform completes.

```bash
# 1) Foundation
cd 01-base-infra
terraform init
terraform apply

# 2) Storage connection
cd ../02-storage-connection
terraform init
terraform apply

# 3) Cosmos connection
cd ../03-cosmos-connection
terraform init
terraform apply

# 4) AI Search connection
cd ../04-aisearch-connection
terraform init
terraform apply

# 5) Project capability host
cd ../05-project-capability
terraform init
terraform apply

# 6) Durable Foundry agent orchestrator infrastructure
cd ../06-function-tool
terraform init
terraform apply

# Create the demo agent and publish the orchestrator after stack 06 is applied
cd app
python -m pip install -r requirements.txt
python create_agent.py
func azure functionapp publish contoso-func-agent-tool --python
```

The folder names are an ordering convention only; the stacks do not read sibling
state files.

## Teardown

Destroy stack 06 and stack 05 before their shared stack 01 dependencies, then
destroy the connection stacks and foundation. The project capability host must
be removed before the account, and the account should be purged so the delegated
subnets can be reused:

```bash
cd 06-function-tool && terraform destroy
cd ../05-project-capability && terraform destroy
cd ../04-aisearch-connection && terraform destroy
cd ../03-cosmos-connection && terraform destroy
cd ../02-storage-connection && terraform destroy
cd ../01-base-infra && terraform destroy
```

## Notes & assumptions

- **Independent state.** The example uses local state for simplicity. Production
  deployments should give each stack a separate remote backend key and rely on
  Azure data lookups or a governed resource catalog for cross-stack discovery.
- **Example provisions the BYO dependencies.** Unlike the module's pure
  bring-your-own contract, this example also creates the VNet, DNS zones,
  Storage, Cosmos, and AI Search so it runs standalone. In production those
  typically already exist and would be referenced by ID.
- **Identities.** The Foundry account and project use their own system-assigned
  identities. Dependency resources also enable system-assigned identities where
  supported.
- **Connection metadata.** Connection `metadata` (`ApiType` / `ResourceId` /
  `location` / `Type`) reflects common Standard Agent requirements; adjust to
  your tenant if your Foundry API version expects different keys.
- **Global names.** Storage, Cosmos DB, and Azure AI Search names must satisfy
  each Azure service's naming and uniqueness requirements.
