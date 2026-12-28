# Linux user service

The [systemd user unit](logseq-mcp.service) keeps the MCP server on the same
host as the Logseq desktop API. It starts with the user manager and restarts
after a process failure. It does not launch Logseq or select a graph.

## Install

Run the [frozen build and tests](../README.md#build-and-test), then run these
commands from the project root:

```sh
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
install -d "$HOME/.local/bin" "$config_dir/systemd/user"
install -d -m 0700 "$config_dir/logseq-mcp"
install -m 0755 build/logseq-mcp "$HOME/.local/bin/logseq-mcp"
install -m 0644 deploy/logseq-mcp.service "$config_dir/systemd/user/logseq-mcp.service"
```

Create `$config_dir/logseq-mcp/server.env` with mode `0600`. Set
`LOGSEQ_TOKEN` and a different `LOGSEQ_MCP_TOKEN` there as `NAME=value`.
Add only the [configuration overrides](../README.md#run-locally) you need.
Configure the MCP client to send the matching `LOGSEQ_MCP_TOKEN`; the client
does not need the desktop API token. Keep this file outside the repository.

Stop any foreground instance before enabling the service:

```sh
systemd-analyze --user verify "$config_dir/systemd/user/logseq-mcp.service"
systemctl --user daemon-reload
systemctl --user enable --now logseq-mcp.service
systemctl --user status logseq-mcp.service
```

## Verify or troubleshoot

| Check | What it establishes |
| --- | --- |
| `systemctl --user status logseq-mcp.service` | The managed process is running. |
| Authenticated `GET /healthz` | The HTTP listener accepts the client credential. |
| MCP `server/discover` | The client and server can exchange modern MCP requests. |
| `active_graph`, then `get_page` on a known scratch page | The service can reach the desktop API and the intended graph is open. |

If discovery works but `active_graph` fails, check whether Logseq is open,
its desktop HTTP API is enabled on the configured port, and the server has
the matching desktop credential. If the graph differs, select the intended
graph in Logseq before writing. For service startup errors, use
`journalctl --user -u logseq-mcp.service`.

## Upgrade and roll back

Build and test the candidate from a known revision. Save the prior installed
binary before replacing it. This assumes an existing installation:

```sh
bin="$HOME/.local/bin/logseq-mcp"
cp -p "$bin" "$bin.previous"
install -m 0755 build/logseq-mcp "$bin.next"
mv -f "$bin.next" "$bin"
systemctl --user restart logseq-mcp.service
```

Repeat discovery and the read-only graph and page checks after restarting.
If the release also changes the unit, back up the installed unit, install the
new one, and run `systemctl --user daemon-reload` before restarting.

To roll back, restore the saved binary and, if changed, the saved unit.
Reload the user manager if the unit changed, restart, and repeat the same
checks. To stop using the service altogether, run
`systemctl --user disable --now logseq-mcp.service`.
