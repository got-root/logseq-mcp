# Changelog

## v0.3.0

- **Breaking: write tools return structured JSON receipts.** Every write tool
  now returns one receipt whose `outcome` is `verified`, `already_satisfied`,
  or `not_applied`, instead of a bare Logseq entity or sentence.
  `append_note` reports an already-present note as `already_satisfied` rather
  than `already_present`. Failures carry a `rejected_before_write`,
  `unsupported_api`, or `outcome_unknown` label; the last names the method and
  target and gives retry guidance. Callers that parse the old responses must
  be updated. Repeating a call whose result is already in place sends no
  write, and a repeated delete reports `already_satisfied`. (#5)
- **Recycle safeguards.** Writes that would change a recycled block or page,
  reuse its UUID, or use it as a target or parent are refused before anything
  is sent. Delete receipts report when Logseq moved an item to Recycle.
  `create_page` refuses a title held by a recycled page; if Logseq restores
  such a page without reporting it, the receipt is `not_applied` with a note
  naming the restored page. Creating a tag whose name is held in Recycle is
  not yet refused. (#5)
- Add `list_pages`, which lists a graph's pages in title order with a
  case-insensitive ASCII `filter`, `limit`, and `cursor`, plus a per-page
  marker for whether Logseq classifies the page as a tag or a property. It
  reads the whole page set per call, so a list exceeding the 512 KB desktop
  response cap cannot be returned, and Recycle membership is not reported.
  (#5)
- Add native tag tools: `create_tag` creates and verifies a native tag,
  `get_tag` resolves a name as a tag, ordinary page, ambiguous, or missing,
  and `list_tags` lists native tags. `create_tag` refuses ordinary-page and
  ambiguous-name collisions, and as a write tool it needs its own MCP client
  grant and approval. (#4)
- Fix `set_property` read-back verification on DB graphs. Number and string
  values are unwrapped from Logseq's property-entity shape before comparison,
  so a successful write is no longer reported as `not_applied` and a safe
  retry can report `already_satisfied`. Raw boolean and JSON values and
  missing properties are unchanged. Node/reference property values remain
  unverified. (#8)
- Raise the `/mcp` request body limit from 4 MiB to 16 MiB with the Blood
  0.0.27 default; requests above it receive HTTP 413. (#6)
- Add a native Linux aarch64 release archive. Tagged releases now publish
  Linux x86-64, Linux aarch64, and macOS arm64 archives plus `SHA256SUMS.txt`.
  The macOS archive still requires macOS 15 or later. The `verify` PR label
  opts into the full native build matrix. (#3)
- Upgrade Blood from 0.0.25 to 0.0.28, add `BLOOD_UPGRADE.md`, and add a
  Taskfile whose `task verify` runs build, frozen check, lint, and the
  non-live native tests in CI's order. Internal lint cleanup now passes
  decoded argument structs by name; MCP arguments, defaults, and receipts are
  unchanged. (#1, #2, #6, #7, #10)
- Add an opt-in live Logseq suite with run-scoped names and always-run
  cleanup. It passed 6/6 on a disposable `logseq_db_Demo` graph, covering
  reads, page lifecycle and cursor pagination, block and note writes, native
  tags, number/string/boolean/JSON properties, retries, and Recycle refusals.
  CI remains fixture-only. Ordinary test pages remain in Recycle until purged
  manually. (#9)
- Preserve Logseq's error text on failed desktop calls and stop listing
  `graph` twice in a tool's `required` schema when all other fields are
  optional. (#4)

## v0.2.1

- Add a native Apple Silicon build for macOS 15 or later alongside the Linux
  x86-64 build. The macOS archive contains the standalone server executable.

## v0.2.0

- Initial release of the Blood server for Logseq desktop database graphs,
  using modern Streamable HTTP.
- Provides graph and page lookup, search, block and page editing, child page
  creation and reparenting, and tag and typed-property mutations. Writes
  check the expected graph and verify the result by reading it back.
- Includes a loopback-default systemd user service, a separate MCP client
  bearer token, and upgrade and rollback instructions.
- Live testing covered OpenCode discovery after a service restart, page and
  block operations, verified note retries, and page recycling. Tags and typed
  properties have fixture coverage only. Meeting capture passed on synthetic
  data; the real O3 workflow is still untested.
