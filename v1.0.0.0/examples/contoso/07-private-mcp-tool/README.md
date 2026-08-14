# Stack 07: Private Foundry-to-MCP tool proof

## Purpose

This independent Terraform root proves the private tool-call direction from a
Microsoft Foundry Standard Agent to an internal MCP server:

```text
Foundry agent runtime
  -> delegated Foundry agent subnet
  -> private VNet routing and DNS
  -> internal Azure Container Apps environment
  -> dedicated MCP subnet
  -> Streamable HTTP /mcp endpoint
  -> private_network_proof tool
  -> nonce returned to Foundry
```

Stack 06 is unchanged and continues to prove the opposite direction: Function
App to Foundry agent.

## Ownership

Stack 01 owns the shared network, including `contoso-snet-mcp` at
`10.20.4.0/24`, delegated to `Microsoft.App/environments`.

Stack 07 looks up that subnet and owns:

- Azure Container Registry;
- user-assigned identity and `AcrPull` role;
- internal Container Apps environment;
- private DNS zone and wildcard record for the internal environment;
- private MCP Container App;
- deterministic MCP proof server and Foundry proof clients.

Stack 07 discovers stack 01 resources directly from Azure and does not read its
Terraform state. The PowerShell runner reads stack 01 local state only as a
preflight check that the updated base stack was applied.

## Prerequisites

Apply the updated stack 01 first:

```powershell
terraform -chdir="../01-base-infra" init
terraform -chdir="../01-base-infra" apply
```

The deployment machine must have:

- Terraform 1.9 or later;
- Azure CLI authenticated with `az login`;
- Python 3.12;
- private connectivity and DNS access to the Contoso VNet;
- permission to create the stack 07 resources and run an ACR build;
- `Foundry User` on the existing Foundry project.

Change `container_registry_name` in `terraform.tfvars` if the supplied ACR name
is not globally unique.

## One-command deployment and proof

From this directory:

```powershell
.\deploy-and-test.ps1
```

The script:

1. validates that stack 01 exposes the MCP subnet;
2. initializes and applies stack 07;
3. runs the MCP image build remotely in ACR;
4. writes `.env` from Terraform outputs;
5. resolves the private Container App hostname;
6. calls `tools/list` and `private_network_proof` directly;
7. creates a Foundry prompt-agent version with only that MCP tool;
8. invokes the agent with a unique nonce;
9. approves only the expected server, tool, and arguments;
10. verifies that the nonce appears in the MCP tool result.

Use noninteractive Terraform approval when appropriate:

```powershell
.\deploy-and-test.ps1 -AutoApprove
```

Reuse existing infrastructure or agent versions:

```powershell
.\deploy-and-test.ps1 -SkipTerraformApply -SkipAgentCreation
```

## Manual workflow

```powershell
terraform init
terraform validate
terraform apply

Copy-Item .env.example .env
terraform output -raw mcp_server_url
```

Update `PRIVATE_MCP_SERVER_URL` in `.env`, then:

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe test_mcp_server.py direct-proof-001
.\.venv\Scripts\python.exe create_mcp_agent.py
.\.venv\Scripts\python.exe invoke_mcp_agent.py foundry-proof-001
```

## Proof criteria

A successful run must show:

- `contoso-snet-mcp` is delegated to `Microsoft.App/environments`;
- the Container Apps environment has an internal load balancer;
- the MCP FQDN resolves through its private DNS zone;
- direct MCP discovery exposes only `private_network_proof`;
- the direct MCP result returns its input nonce;
- Foundry emits an approval request for `private_network_proof`;
- the final MCP call output contains the Foundry test nonce.

This proves Foundry-to-private-MCP connectivity. It does not by itself prove
application-layer authentication because this minimal proof relies on network
isolation. Add APIM or Entra token validation and a Foundry project connection
before using the pattern for production tools.

## Security notes

- The Container Apps environment is internal-only.
- The Container App enables ingress on the environment's private load balancer;
  it is not exposed through a public Container Apps environment.
- The proof tool is stateless and read-only.
- Tool approval is always required and the client rejects unexpected tool calls.
- ACR is public in this proof so `az acr build` can run from the deployment
  machine. For production, add ACR private networking and build from a
  VNet-connected runner.

## Teardown

Destroy stack 07 before stack 01:

```powershell
terraform destroy
```
