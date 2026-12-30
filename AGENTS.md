# Working on Logseq MCP

- Write server code and automated tests in Blood. Keep `package.blood`'s
  toolchain pin and `package.lock` aligned. Run `task fetch` once for a fresh
  package cache, then `task verify` for the frozen check, lint, build, and
  native tests in [README.md](README.md). `task verify` runs
  `bash scripts/build.sh` first to generate the server version from
  `package.blood` and build the executable used by the smoke test.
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
