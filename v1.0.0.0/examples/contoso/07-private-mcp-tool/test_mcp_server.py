import asyncio
import json
import os
import sys
import uuid
from pathlib import Path

from dotenv import load_dotenv
from fastmcp import Client

load_dotenv(Path(__file__).with_name(".env"))


async def main() -> None:
    server_url = os.environ["PRIVATE_MCP_SERVER_URL"]
    request_id = sys.argv[1] if len(sys.argv) > 1 else f"direct-proof-{uuid.uuid4()}"

    async with Client(server_url) as client:
        tools = await client.list_tools()
        tool_names = [tool.name for tool in tools]
        print(f"Discovered tools: {tool_names}")
        if "private_network_proof" not in tool_names:
            raise RuntimeError("private_network_proof was not exposed by the MCP server.")

        result = await client.call_tool(
            "private_network_proof",
            {"request_id": request_id},
        )

    serialized_result = json.dumps(
        result.model_dump(mode="json") if hasattr(result, "model_dump") else str(result),
        indent=2,
        default=str,
    )
    print(serialized_result)

    if request_id not in serialized_result:
        raise RuntimeError(
            f"The direct MCP result did not contain request_id '{request_id}'."
        )

    print(f"Direct private MCP proof succeeded for request_id '{request_id}'.")


if __name__ == "__main__":
    asyncio.run(main())
