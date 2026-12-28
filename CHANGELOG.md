# Changelog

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
