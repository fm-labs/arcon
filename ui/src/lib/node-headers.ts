// The local arcon. Requests for it go out without an x-arcon-node header.
export const LOCAL_NODE = "localhost";

/**
 * Headers that send a request to a node through the node proxy (ARCON_NODE_PROXY_ENABLED).
 * No header for the local arcon.
 */
export const nodeHeaders = (node?: string | null): Record<string, string> =>
    node && node !== LOCAL_NODE ? { "x-arcon-node": node } : {};
