# Logseq MCP

A Blood MCP server for Logseq desktop DB graphs. It provides page and block
lookup, search, and verified writes over modern Streamable HTTP.

## Build and test

Use Blood `0.0.28`, Bash, `jq`, and Task. Fetch the pinned packages once for a
fresh cache, then run the helper:

```sh
task fetch
task verify
```

`task verify` runs the build script, `blood --frozen check`,
`blood --frozen lint`, and the non-live native test suite in that order. Run
`task --list` for the individual `build`, `check`, `lint`, `test`, `test-list`,
and `clean` tasks. Extra arguments after `--` reach `blood test`, for example:

```sh
task test -- --show-output
task test -- -k 'property' --show-output
```

Use `task test-list` to list the selected tests without running them. It omits
the execution-only `--engine` and `--timeout` options, which Blood rejects
together with `--list`:

```sh
task test-list
task test-list -- -k 'property'
```

The build script embeds the `package.blood` version in the executable through
a generated Blood source file. Re-run it after changing the manifest version.
`task build` runs the script, and the `check`, `lint`, `test`, and `test-list`
tasks depend on it so they do not use a stale generated file or executable.

The native Blood tests exercise the HTTP handler and use a loopback fixture for
the desktop API. One test launches `build/logseq-mcp` and checks discovery over
a loopback socket. These tests use dummy credentials and leave the desktop
graph alone.

### Live tests

Tests tagged `live` run the same MCP handler against the Logseq graph that is
open on the desktop. Use a disposable DB graph, not a graph with content you
need.

Set `LOGSEQ_LIVE_GRAPH` to the exact `url` returned by `active_graph` and
`LOGSEQ_TOKEN` to the **desktop API token** (not the MCP client's
`LOGSEQ_MCP_TOKEN`). `LOGSEQ_LIVE_PORT` is optional and defaults to `12315`.
Then run:

```sh
task live-test
```

The task calls `scripts/live-tests.sh`. The wrapper generates a
`LOGSEQ_LIVE_RUN` identifier, runs the live tests, and then runs the
`live-cleanup` test even if the live suite fails. Cleanup uses
MCP tools to delete the pages, tags and property definitions created by that
run. Ordinary pages go to Recycle, where Logseq keeps them; tag and property
pages are hard-retracted. Pages already in Recycle are left there. Empty
Recycle manually when convenient. A separate purge tool is future work.

The graph is checked before each test's first write; a URL mismatch stops the
test. Cleanup only touches names containing the generated run identifier. If
the wrapper is interrupted, or cleanup fails, test artifacts can remain.
To clean a run manually, set the same `LOGSEQ_LIVE_RUN` and run
`blood --frozen test --tag live-cleanup --engine native --timeout 120`.

Extra arguments after `--` are passed to the live test command, for example:

```sh
task live-test -- --show-output
task live-test -- -k 'property writes' --show-output
```

The live tests fail if only one of `LOGSEQ_LIVE_GRAPH` and `LOGSEQ_LIVE_TOKEN`
is set, and skip when both are absent. The wrapper sets `LOGSEQ_LIVE_TOKEN`
from `LOGSEQ_TOKEN` and sets `BLOOD_NO_VERDICT_CACHE=1` so a previous verdict
cannot replace a live run.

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
| `active_graph`, `get_page`, `get_page_blocks`, `get_block`, `search`, `get_tag`, `list_tags`, `list_pages` | Graph identity, lookup, block trees, search, native tag discovery and page inventory. |
| `append_note`, `append_block`, `prepend_block`, `insert_block`, `update_block`, `move_block`, `delete_block` | Block mutations. Every call returns a write receipt. |
| `create_page`, `rename_page`, `delete_page` | Page lifecycle. Supply `parent` to create a sub-page using Logseq's `Title #Page` insertion path. |
| `move_page` | Reparent an existing page using the desktop move operation. |
| `create_tag`, `add_tag`, `remove_tag`, `set_property`, `remove_property` | Native tag creation, tag membership and property value mutations. `add_tag` and `remove_tag` only apply a tag that already exists. |

### Write receipts

Every write tool reads the target before writing, reads it back after, and
answers with one JSON receipt. The `outcome` field tells an agent what it
knows:

| `outcome` | Meaning | Is the graph in the requested state? |
| --- | --- | --- |
| `verified` | A write was sent and read-back shows the requested state. | Yes, when the receipt was built. |
| `already_satisfied` | Read-back already showed the requested state, so no write was sent. | Yes. |
| `not_applied` | Logseq accepted a write, but read-back shows the requested state did not result. | No. `note` says what was found. |

A receipt carries what the tool changed where that applies: `block` for block
tools, `page` for page tools and `tag` for `create_tag`. `note` adds what an
agent needs to know, such as an item being in Recycle.

Read-back checks what each tool names, and nothing more. For `insert_block`
that is the block's UUID, content and parent; where it landed relative to the
target, before or after it, is not checked.

Errors carry a label that an agent can match:

- `rejected_before_write:` the request was refused, or a read before the write
  failed. Nothing was written. Fix the request or read the target again.
- `unsupported_api:` the Logseq build does not expose the method. Nothing was
  written.
- `outcome_unknown:` a write was sent and its result could not be confirmed,
  because Logseq did not answer, read-back failed, or the active graph changed
  during the call. The graph may have changed. The message names the method and
  target and says how to retry.

Retries are safe because every write tool checks the requested state before
writing. Reuse the same UUIDs, titles and values when retrying an
`outcome_unknown` error:

- An `append_note` or block retry whose UUID already holds the requested
  content returns `already_satisfied`.
- A `delete_block` or `delete_page` retry on an item that is no longer there
  returns `already_satisfied`. This cannot tell your earlier delete from a
  delete made elsewhere.
- A `create_tag` retry finds the tag by name and returns `already_satisfied`.

Use the graph URL for the intended graph; don't substitute the currently open
graph if it differs. The active graph is checked after each step that reads from
Logseq and immediately before every write. These checks do not make the desktop
graph selection atomic with a write.

Keep tool grants and write approvals in the MCP client. The supplied token
authenticates the connection to this server; it does not grant different
permissions per tool. The desktop app determines which graph is open and
which operations it supports. `create_tag` is a write tool and needs its own
grant and approval in the client; `get_tag`, `list_tags` and `list_pages` are
read-only.

### Recycle

Deleting does not necessarily remove a page or block for good. Logseq may move
it to Recycle, where it still exists under its UUID and keeps its title. The
receipt then says `verified` with a `note` that the item is in Recycle. Without
that note, the item no longer resolves by its UUID.

A page in Recycle still owns its title. Asked to create a page with that title,
Logseq restores the recycled page with its old content and UUID instead of
making a new one. When Logseq reports the recycled page for that title,
`create_page` refuses the request before writing anything. When Logseq does not
report it, the write goes ahead, Logseq restores the page, and the receipt is
`not_applied` with a note naming the restored page's UUID. Either way no new
page is created. To use that title again, restore the page or delete it
permanently in Logseq, or choose another title. This server has no tool for
restoring or purging a recycled page.

A block in Recycle is treated the same way. A write that would change a block
or page in Recycle, reuse its UUID, or use it as a target or parent is refused
before anything is sent. The tag and property tools refuse such a target too.
Creating a tag with the name of a tag that is in Recycle is not refused.

### Native tags

A native tag is a Logseq class. It is not the same as an ordinary page with the
same title, and it is not the `Page Tags` property, which stores
`:logseq.property/page-tags` without adding a native tag. To create and apply
one:

1. Run `create_tag` with a title. It calls Logseq's native tag-creation API
   (`logseq.DB.createTag`), then reads the tag back by name before reporting
   success. The receipt is `{"outcome":"verified","tag":{...}}` with the tag's
   `id`, `uuid`, `title` and `ident`.
2. Apply it to a page or block with `add_tag`, using the tag title from the
   receipt. `add_tag` verifies the tag is in the target's native `tags` field.
3. Use `get_tag` when you need to know what a name refers to. It returns a
   `status` of `tag`, `ambiguous`, `ordinary_page` or `missing`. `list_tags`
   lists native tags up to a `limit` of 500; its order is Logseq's and is not
   stable across calls.

`create_tag` is safe to retry with the same title. A retry finds an existing
native tag by name and returns `{"outcome":"already_satisfied",...}` without
writing again. Logseq matches tag names without regard to case, so a retry of
`person` returns an existing `Person` tag, and the receipt shows the stored
title.

Its errors carry a label that an agent can match:

- `rejected_before_write:` the title is invalid, an ordinary page already has
  that title, or several native tags share the name. Nothing was written or
  converted. `create_tag` never turns a page into a tag.
- `unsupported_api:` the Logseq build does not expose the method. Nothing was
  written. Create the tag in the Logseq UI and apply it with `add_tag`.
- `outcome_unknown:` a write was sent and could not be confirmed, or the
  active graph changed during the call. A tag with that title may now exist.
  Run `create_tag` again with the same title and graph before writing
  anything else; an existing tag is returned without another write.

The graph is checked before and after each step. These checks are separate
calls, so a graph switch between the final check and the write, or a switch
away and back between two checks, is not detected.

### Page inventory

`list_pages` lists the pages of the graph in the title order Logseq returns
them in.

- `filter` matches text anywhere in a title. Case is ignored for ASCII
  letters; other scripts are matched exactly.
- `limit` (default 100, at most 500) bounds one call. When more pages match,
  the receipt carries `next_cursor`; pass it back to continue after the last
  page returned. A cursor names a page, so it stops working if that page is
  renamed or deleted between calls.
- Each page says `is_tag` and `is_property`, taken from Logseq's own lists of
  tags and properties. A page can be both.

Logseq has no server-side paging or filtering, so every call reads the whole
page set and this server filters it. A graph whose page list exceeds the 512
KB desktop response limit cannot be listed; the tool returns an error that
says so. `list_pages` does not report whether a page is in Recycle.

## Validated baseline

- Live OpenCode checks covered discovery after a systemd restart, graph and
  page lookup, search, note append and same-UUID retry, page creation and
  reparenting, rename, block insert/update/move/delete, and page recycling.
- The synthetic meeting pilot confirmed two notes landed on the same page in
  append order. A live meeting workflow and later rediscovery are still
  untested.
- Tagged live tests against the installed Logseq desktop build on 2026-12-30
  covered read tools, page and block writes, safe retries, `list_pages`
  pagination and tag/property classification, native tags, typed properties,
  Recycle refusals, and renaming onto an existing title. They ran on the local
  DB graph `logseq_db_Demo`.
- The live wrapper's cleanup was exercised on a passing run and on a
  deliberately failing run. In both cases it left no active test pages;
  ordinary pages remained in Recycle for manual purging.
- Native tag creation and lookup (`create_tag`, `get_tag`, `list_tags`) have
  fixture and live coverage, including `logseq.DB.createTag`,
  `logseq.DB.getTagsByName` and `logseq.DB.getAllTags`. An unsupported build is
  reported as `unsupported_api` rather than by a fallback.
- `set_property` and `remove_property` have fixture and live coverage for
  number, string, boolean and JSON values. On a DB graph,
  `logseq.Editor.getBlockProperty` returns a property entity whose `value`
  holds the value, so the server
  unwraps it before comparing. New custom properties use plain names; the
  installed build rejected a new qualified `user.property/...` key. Node or
  reference values are not covered: Logseq returned the referenced page title
  for a value set by entity ID, so such a value may not round-trip.
- The write receipts, the Recycle checks and `list_pages` have fixture and
  live coverage. Recycled pages are confirmed to report
  `:logseq.property/deleted-at`, which the refusals rely on.
- Renaming a page onto a title another page holds is now exercised live. The
  installed build rejects the write with HTTP 500, and the server reports
  `outcome_unknown` because the write was sent and could not be confirmed.
- The live checks above were made after write receipts were introduced. The
  earlier OpenCode checks used the previous plain-entity and sentence
  responses.
