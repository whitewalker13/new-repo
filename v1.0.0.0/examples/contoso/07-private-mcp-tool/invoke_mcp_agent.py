import json
import os
import sys
import uuid
from pathlib import Path

from azure.ai.projects import AIProjectClient
from azure.identity import DefaultAzureCredential
from dotenv import load_dotenv
from openai.types.responses.response_input_param import (
	McpApprovalResponse,
	ResponseInputParam,
)

load_dotenv(Path(__file__).with_name(".env"))


def dump_item(item: object) -> dict:
	if hasattr(item, "model_dump"):
		return item.model_dump(mode="json")
	return {"value": str(item)}


def main() -> None:
	project_endpoint = os.environ["FOUNDRY_PROJECT_ENDPOINT"]
	agent_name = os.environ["FOUNDRY_AGENT_NAME"]
	request_id = sys.argv[1] if len(sys.argv) > 1 else f"mcp-proof-{uuid.uuid4()}"

	project = AIProjectClient(
		endpoint=project_endpoint,
		credential=DefaultAzureCredential(),
	)
	openai = project.get_openai_client()

	response = openai.responses.create(
		input=(
			"Call private_network_proof with request_id "
			f"'{request_id}'. Return the exact tool result."
		),
		extra_body={
			"agent_reference": {
				"name": agent_name,
				"type": "agent_reference",
			}
		},
	)

	approval_input: ResponseInputParam = []
	for item in response.output:
		if item.type != "mcp_approval_request" or not item.id:
			continue

		tool_name = getattr(item, "name", "")
		server_label = getattr(item, "server_label", "")
		arguments = getattr(item, "arguments", "")
		print(
			"Approval request: "
			f"server={server_label}, tool={tool_name}, arguments={arguments}"
		)

		approved = (
			server_label == "contoso-private-mcp"
			and tool_name == "private_network_proof"
			and request_id in str(arguments)
		)
		approval_input.append(
			McpApprovalResponse(
				type="mcp_approval_response",
				approve=approved,
				approval_request_id=item.id,
			)
		)

	if not approval_input:
		raise RuntimeError("The agent did not request approval for the MCP tool call.")

	response = openai.responses.create(
		input=approval_input,
		previous_response_id=response.id,
		extra_body={
			"agent_reference": {
				"name": agent_name,
				"type": "agent_reference",
			}
		},
	)

	output_items = [dump_item(item) for item in response.output]
	serialized_output = json.dumps(output_items, indent=2, default=str)
	print(serialized_output)
	print(f"Agent response: {response.output_text}")

	if request_id not in serialized_output:
		raise RuntimeError(
			"The MCP tool output did not contain the expected request_id "
			f"'{request_id}'."
		)

	print(f"Private Foundry-to-MCP proof succeeded for request_id '{request_id}'.")


if __name__ == "__main__":
	main()
