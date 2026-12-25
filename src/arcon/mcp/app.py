from fastmcp import FastMCP
from fastmcp.server.auth import DebugTokenVerifier, StaticTokenVerifier, TokenVerifier

from arcon.config import API_VERSION, ARCON_DEV_MODE, ARCON_MCP_ENABLED, ARCON_MCP_TOKEN
from arcon.plugin.containers.mcp import ContainersFastMcpProvider
from arcon.plugin.tools.mcp import ToolsFastMcpProvider


class DenyAllTokenVerifier(TokenVerifier):
    def verify_token(self, token):
        return None


if ARCON_MCP_ENABLED and ARCON_DEV_MODE:
    verifier = DebugTokenVerifier(
        validate=lambda token: token.startswith("dev-"),
        client_id="development-client",
        scopes=["test:read", "test:write"],
        required_scopes=["test:read"],
    )
elif ARCON_MCP_ENABLED:
    verifier = StaticTokenVerifier(
        required_scopes=["read"],
        tokens={
            ARCON_MCP_TOKEN: {
                "client_id": "mcp-client",
                "scopes": [
                    "read",
                ],
            },
        },
    )
else:
    verifier = DenyAllTokenVerifier()


mcp = FastMCP("Arcon MCP", version=API_VERSION, auth=verifier)
mcp.add_provider(ToolsFastMcpProvider())
mcp.add_provider(ContainersFastMcpProvider())
