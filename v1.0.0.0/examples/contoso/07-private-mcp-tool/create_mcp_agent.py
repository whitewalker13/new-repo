import os
from pathlib import Path

from azure.ai.projects import AIProjectClient
from azure.ai.projects.models import MCPTool, PromptAgentDefinition
from azure.identity import DefaultAzureCredential
from dotenv import load_dotenv

load_dotenv(Path(__file__).with_name(".env"))


def main() -> None:
	project_endpoint = os.environ["FOUNDRY_PROJECT_ENDPOINT"]
	model_deployment_name = os.environ["FOUNDRY_MODEL_DEPLOYMENT_NAME"]
	agent_name = os.environ["FOUNDRY_AGENT_NAME"]
	mcp_server_url = os.environ["PRIVATE_MCP_SERVER_URL"]

	project = AIProjectClient(
		endpoint=project_endpoint,
		credential=DefaultAzureCredential(),
	)

	mcp_tool = MCPTool(
		server_label="contoso-private-mcp",
		server_url=mcp_server_url,
		allowed_tools=["private_network_proof"],
		require_approval="always",
	)

	agent = project.agents.create_version(
		agent_name=agent_name,
		definition=PromptAgentDefinition(
			model=model_deployment_name,
			instructions=(
				"For private MCP connectivity validation, always call "
				"private_network_proof with the request_id supplied by the user. "
				"Return the request_id, server, timestamp_utc, and message exactly "
				"as returned by the tool. Never claim success without a tool result."
			),
			tools=[mcp_tool],
		),
	)

	print(
		f"Created MCP proof agent '{agent.name}' version '{agent.version}' "
		f"using server '{mcp_server_url}'."
	)


if __name__ == "__main__":
	main()
