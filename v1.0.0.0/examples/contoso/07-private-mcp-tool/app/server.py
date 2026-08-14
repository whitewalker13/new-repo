import os
from datetime import datetime, timezone

import uvicorn
from fastmcp import FastMCP
from fastmcp.server.http import create_streamable_http_app

mcp = FastMCP("contoso-private-network-proof")


@mcp.tool()
def private_network_proof(request_id: str) -> dict[str, str]:
	"""Return evidence that Foundry invoked this private MCP server."""
	return {
		"request_id": request_id,
		"tool": "private_network_proof",
		"server": os.getenv("CONTAINER_APP_NAME", "contoso-private-mcp"),
		"timestamp_utc": datetime.now(timezone.utc).isoformat(),
		"message": "Private Foundry-to-MCP tool invocation succeeded.",
	}


app = create_streamable_http_app(
	mcp,
	streamable_http_path="/mcp",
	stateless_http=True,
)


if __name__ == "__main__":
	uvicorn.run(app, host="0.0.0.0", port=int(os.getenv("PORT", "8000")))
