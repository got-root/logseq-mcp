# Working on Logseq MCP

- Write server code and automated tests in Blood. Keep `package.blood`'s
  toolchain pin and `package.lock` aligned. Run the frozen check, lint,
  build, and native tests in [README.md](README.md). Build before testing:
  the binary smoke test launches `build/logseq-mcp`.
- Keep the server generic. Preserve existing tool arguments and receipts
  unless you intentionally change and document the contract. Confirm new
  operations against the relevant Logseq API and distinguish fixture
  coverage from live verification.
- Use fake graphs and dummy credentials in automated tests. Live tests need
  explicit scope and graph confirmation; every live write requires user
  approval. Keep tokens and private graph content out of source, fixtures,
  CI, and logs. Put tool grants and approval policy in the MCP client.
- Follow [RELEASING.md](RELEASING.md) for release changes and
  [deploy/README.md](deploy/README.md) for service operations. Do not stage,
  commit, push, tag, publish, or change the installed service unless asked.
