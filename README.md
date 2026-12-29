# Logseq MCP

A Blood MCP server for Logseq desktop DB graphs. It provides page and block
lookup, search, and verified writes over modern Streamable HTTP.

## Build and test

Use Blood `0.0.26`, Bash, and `jq`. Fetch the pinned packages once for a fresh
cache, then run the build script before the remaining checks:

```sh
blood pkg fetch
bash scripts/build.sh
blood --frozen check
blood --frozen lint
blood --frozen test --engine native --timeout 20
```

The build script embeds the `package.blood` version in the executable through
a generated Blood source file. Re-run it after changing the manifest version.

The native Blood tests exercise the HTTP handler and use a loopback fixture for
the desktop API. One test launches `build/logseq-mcp` and checks discovery over
a loopback socket. The tests use dummy credentials and leave the desktop graph
alone.

For version tags, CI packaging, and publishing, see [RELEASING.md](RELEASING.md).
To move to a newer Blood release, see [BLOOD_UPGRADE.md](BLOOD_UPGRADE.md).

## Run locally

Start the desktop HTTP API in Logseq and open the intended DB graph.
With both tokens exported in the server environment, run `./build/logseq-mcp`:

| Variable | Purpose |
| --- | --- |
| `LOGSEQ_TOKEN` | Desktop API bearer token; only the server needs it. |
| `LOGSEQ_MCP_TOKEN` | Separate bearer token for local MCP clients. |
| `LOGSEQ_PORT` | Desktop API port; defaults to `12315`. |
| `LOGSEQ_MCP_PORT` | MCP listener port; defaults to `12316`. |
| `LOGSEQ_MCP_HOST` | IPv4 listener address; defaults to `127.0.0.1`. |
| `LOGSEQ_MCP_ALLOW_PLAINTEXT` | Set to `1` to permit a non-loopback bind. Keep the default loopback bind for a local TLS proxy. |

Point a modern MCP client at `http://127.0.0.1:12316/mcp` and configure
`Authorization: Bearer <LOGSEQ_MCP_TOKEN>`. The server accepts protocol
`2026-07-28` and returns a single JSON response per POST. It keeps no MCP
session across requests and refuses browser origins. Clients send the modern
MCP metadata in the request body and matching HTTP headers; no `initialize`
handshake is used. Keep both bearer tokens out of source control. Only the
MCP token belongs in the client configuration.

For background operation, see the [systemd user-service runbook](deploy/README.md).

## Tools

| MCP tool | Purpose |
| --- | --- |
| `active_graph`, `get_page`, `get_page_blocks`, `get_block`, `search` | Graph identity, lookup, block trees and search. |
| `append_note`, `append_block`, `prepend_block`, `insert_block`, `update_block`, `move_block`, `delete_block` | Block mutations with read-back. `append_note` returns a note UUID and an `already_present` flag. |
| `create_page`, `rename_page`, `delete_page` | Page lifecycle. Supply `parent` to create a sub-page using Logseq's `Title #Page` insertion path. |
| `move_page` | Reparent an existing page using the desktop move operation. |
| `add_tag`, `remove_tag`, `set_property`, `remove_property` | Tag membership and property value mutations with read-back. |

Use the graph URL for the intended graph; don't substitute the currently open
graph if it differs. `append_note` checks the active graph immediately before
the write and verifies the note UUID, content and parent by reading it back.
Reuse the same note UUID when retrying an unverified write. A matching existing
note returns `already_present: true`; a conflicting UUID is rejected. These
checks do not make the desktop graph selection atomic with a write.
Deletion may move the item to Logseq's Recycle page. A recycled item can still
resolve by UUID; this tool does not permanently purge it.

Keep tool grants and write approvals in the MCP client. The supplied token
authenticates the connection to this server; it does not grant different
permissions per tool. The desktop app determines which graph is open and
which operations it supports.

## Validated baseline

- Live OpenCode checks covered discovery after a systemd restart, graph and
  page lookup, search, note append and same-UUID retry, page creation and
  reparenting, rename, block insert/update/move/delete, and page recycling.
- The synthetic meeting pilot confirmed two notes landed on the same page in
  append order. A live meeting workflow and later rediscovery are still
  untested.
- Tag and typed-property mutations have native fixture coverage only.
