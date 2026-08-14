[CmdletBinding()]
param(
    [switch]$AutoApprove,
    [switch]$SkipTerraformApply,
    [switch]$SkipAgentCreation,
    [switch]$SkipDirectMcpTest,
    [string]$RequestId = "mcp-proof-$([guid]::NewGuid().ToString('N'))"
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Invoke-Native {
    param(
        [string]$Command,
        [string[]]$Arguments
    )

    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Command failed with exit code $LASTEXITCODE."
    }
}

try {
    $stackDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
    $baseStackDirectory = Join-Path $stackDirectory "..\01-base-infra"
    $baseStatePath = Join-Path $baseStackDirectory "terraform.tfstate"
    Set-Location $stackDirectory

    Write-Step "Checking required tools"
    foreach ($command in @("az", "terraform", "py")) {
        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
            throw "Required command not found: $command"
        }
    }

    Write-Step "Checking Azure authentication"
    az account show --output none 2>$null
    if ($LASTEXITCODE -ne 0) {
        az login --output none
        if ($LASTEXITCODE -ne 0) {
            throw "Azure CLI authentication failed."
        }
    }

    Write-Step "Checking Python 3.12"
    $python312 = py -3.12 -c "import sys; print(sys.executable)" 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($python312)) {
        throw "Python 3.12 is required. Install it with: winget install --id Python.Python.3.12 --exact"
    }

    $venvDirectory = Join-Path $stackDirectory ".venv"
    $python = Join-Path $venvDirectory "Scripts\python.exe"
    if (-not (Test-Path $python)) {
        Invoke-Native $python312.Trim() @("-m", "venv", $venvDirectory)
    }

    Write-Step "Installing proof-client dependencies"
    Invoke-Native $python @("-m", "pip", "install", "--upgrade", "pip")
    Invoke-Native $python @("-m", "pip", "install", "-r", "requirements.txt")

    Write-Step "Validating base-infra MCP subnet configuration"
    Invoke-Native "terraform" @("-chdir=$baseStackDirectory", "init", "-backend=false")
    Invoke-Native "terraform" @("-chdir=$baseStackDirectory", "validate")

    $resourceGroup = terraform output "-state=$baseStatePath" -raw resource_group_name 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($resourceGroup)) {
        throw "Apply stack 01 first so the shared MCP subnet exists."
    }

    $mcpSubnetId = terraform output "-state=$baseStatePath" -raw mcp_subnet_id 2>$null
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($mcpSubnetId)) {
        throw "Stack 01 state has no mcp_subnet_id. Apply the updated base-infra stack first."
    }
    Write-Host "MCP subnet: $mcpSubnetId"

    Write-Step "Initializing and validating stack 07"
    Invoke-Native "terraform" @("init")
    Invoke-Native "terraform" @("validate")

    if (-not $SkipTerraformApply) {
        Write-Step "Applying private MCP infrastructure"
        $applyArguments = @("apply")
        if ($AutoApprove) {
            $applyArguments += "-auto-approve"
        }
        Invoke-Native "terraform" $applyArguments
    }

    Write-Step "Writing client environment from Terraform outputs"
    $projectEndpoint = terraform output -raw foundry_project_endpoint
    $modelDeployment = terraform output -raw foundry_model_deployment_name
    $agentName = terraform output -raw foundry_agent_name
    $mcpServerUrl = terraform output -raw mcp_server_url
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to read stack 07 outputs."
    }

    @(
        "FOUNDRY_PROJECT_ENDPOINT=$projectEndpoint"
        "FOUNDRY_MODEL_DEPLOYMENT_NAME=$modelDeployment"
        "FOUNDRY_AGENT_NAME=$agentName"
        "PRIVATE_MCP_SERVER_URL=$mcpServerUrl"
    ) | Set-Content -Path (Join-Path $stackDirectory ".env") -Encoding utf8

    Write-Host "Private MCP endpoint: $mcpServerUrl"

    Write-Step "Resolving the private MCP hostname"
    $mcpHost = ([uri]$mcpServerUrl).Host
    $addresses = @()
    try {
        $addresses = [System.Net.Dns]::GetHostAddresses($mcpHost)
    }
    catch {
        Write-Warning "This machine cannot resolve the VNet-only MCP hostname $mcpHost."
        Write-Warning "The Foundry-to-MCP proof can continue because Foundry resolves the endpoint from its delegated subnet."
    }
    $addresses | ForEach-Object { Write-Host "Resolved address: $($_.IPAddressToString)" }

    if ($SkipDirectMcpTest -or -not $addresses) {
        Write-Step "Skipping the direct MCP test"
        Write-Host "Direct testing requires a VPN, VM, or runner whose DNS resolves the linked Azure Private DNS zone."
    }
    else {
        Write-Step "Testing the MCP server directly"
        Invoke-Native $python @("test_mcp_server.py", "direct-$RequestId")
    }

    if (-not $SkipAgentCreation) {
        Write-Step "Creating a Foundry agent version with the private MCP tool"
        Invoke-Native $python @("create_mcp_agent.py")
    }

    Write-Step "Invoking the private MCP tool through Foundry"
    Invoke-Native $python @("invoke_mcp_agent.py", $RequestId)

    Write-Host "`nPrivate Template 19 MCP proof succeeded." -ForegroundColor Green
}
catch {
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
