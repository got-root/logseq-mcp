# Releasing Logseq MCP

The remote is [`got-root/logseq-mcp`](https://github.com/got-root/logseq-mcp).
Maintainers choose what to release by pushing an annotated version tag.
GitHub Actions builds, verifies, and publishes it. Releases do not install
or restart anyone's local service.

## Prepare and tag a release

1. Open a release PR. Update `version` in [`package.blood`](package.blood)
   and add an exact `## vX.Y.Z` heading with nonempty notes to
   [CHANGELOG.md](CHANGELOG.md). Note tool
   contract changes, upgrade steps and what was verified live. Use patch
   versions for compatible fixes and minor versions for features; while the
   project is on `0.x`, call out incompatible changes explicitly and use a
   minor bump for them.
2. Merge after CI passes. From the reviewed, up-to-date `main`, create and
   push just the release tag. For example, for the initial release:

   ```sh
   git tag -a v0.2.0 -m 'Logseq MCP v0.2.0'
   git push origin refs/tags/v0.2.0
   ```

3. Check the Release workflow and the resulting GitHub Release. It should
   include notes from the changelog, `logseq-mcp-vX.Y.Z-linux-x86_64.tar.gz`,
   and `SHA256SUMS.txt`. The archive contains the tested executable and the
   systemd unit.

The release workflow checks that the tag is annotated, is on `main`'s
history, and matches the version returned by the compiled server. The build
embeds the manifest version so `server/discover` can report it at runtime.
The release workflow runs the same validation as the PR workflow. Only its
publish job can write repository contents, and it publishes the tested artifact
without rebuilding. CI uses dummy credentials and never calls a live graph.

## Install or recover

Download the chosen version and check its archive with `sha256sum --check
SHA256SUMS.txt` from the download directory. Extract it and follow the
[systemd runbook](deploy/README.md) to install or upgrade, retain the previous
binary, and verify discovery and a read-only graph lookup after restart.

If a job fails before publishing, fix the cause. Rerun a transient failure
only when the tag still points to the same reviewed commit. For a code or
packaging fix, release a new version; don't move an existing release tag or
overwrite a published release. If a release is already installed and causes
problems, restore the previous local binary using the runbook.
