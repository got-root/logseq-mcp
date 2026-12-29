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
   push just the release tag. For example:

   ```sh
   git tag -a v0.2.1 -m 'Logseq MCP v0.2.1'
   git push origin refs/tags/v0.2.1
   ```

3. Check the Release workflow and the resulting GitHub Release. It should
   include notes from the changelog and four assets:
   - `logseq-mcp-vX.Y.Z-linux-x86_64.tar.gz`: executable and systemd unit.
   - `logseq-mcp-vX.Y.Z-linux-aarch64.tar.gz`: executable and systemd unit for
     64-bit Arm Linux.
   - `logseq-mcp-vX.Y.Z-macos-arm64.tar.gz`: executable for Apple Silicon
     running macOS 15 or later.
   - `SHA256SUMS.txt`: checksums for all three archives.

The release workflow checks that the tag is annotated, is on `main`'s
history, and matches the version returned by the compiled server. The build
embeds the manifest version so `server/discover` can report it at runtime.
The release workflow runs the same validation as the PR workflow natively on
Linux x86-64, Linux aarch64, and macOS arm64 runners. PRs and pushes to `main`
run it on Linux x86-64 only. To verify a PR on all three platforms before a
release, add the `verify` label; later pushes to that PR keep
the full matrix. These extra checks are not required for merging. Without the
label, a platform-specific regression can first appear in a release build; a
failed build blocks publishing. The publish job waits for all three builds and
publishes their tested archives without rebuilding. Only that job can write
repository contents. CI uses dummy credentials and never calls a live graph.

## Install or recover

Download the archive for your platform and `SHA256SUMS.txt`. Run
`shasum -a 256 <archive>` and compare the result with the entry for that
filename before extracting it. If you downloaded more than one archive, verify
them together with `shasum -a 256 -c SHA256SUMS.txt`.

On Linux, follow the [systemd runbook](deploy/README.md) for install and
rollback. On macOS, follow [Run locally](README.md#run-locally), using the
extracted `./logseq-mcp` executable. After starting the new executable,
verify discovery and a read-only graph lookup.

If a job fails before publishing, fix the cause. Rerun a transient failure
only when the tag still points to the same reviewed commit. For a code or
packaging fix, release a new version; don't move an existing release tag or
overwrite a published release. If a release is already installed and causes
problems, restore the previous local binary using the runbook.
