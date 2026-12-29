# Upgrading Blood

How to move this repository from one Blood toolchain release to the next. Blood
is pre-1.0 and makes no backward-compatibility guarantee between releases, so
treat every bump as a compatibility review rather than a version edit.

Blood's own packages (`http`, `mcp`) ship in lockstep with the compiler, so the
toolchain pin and `package.lock` move together.

## Process

1. **Read the release.** Open the target release page on
   `https://github.com/anomalyco/blood/releases` and read `UPGRADE.md` and the
   "Breaking changes" section. Download `api-diff.txt` from the release assets
   and search it for every `std.*` and package symbol this repository calls.

2. **Map the changes onto this repository.** Work out which changed symbols and
   language rules the server, tests, and manifest actually use. Distinguish
   changes that need an edit from changes that only need a test run. Write both
   down with the evidence, so the next reader can re-check the reasoning.

3. **Bump the pins.** In `package.blood`, set `toolchain` to the new `X.Y.Z`
   version. Update the version in the **Build and test** section of
   `README.md`.

4. **Pin the CI toolchain setup to the new release commit.** In
   `.github/workflows/ci.yml`, change the `setup-blood@<sha>` reference to the
   full commit SHA of the release tag and update its `# vX.Y.Z` comment. Take
   the 40-character SHA from the commit that the release tag points to; do not
   use the short form. Change the `tools/install/install.sh` URL in the
   **Install Blood (Linux aarch64)** step to the same commit. The upstream
   setup action does not support Linux aarch64 hosts, so that release build
   uses the installer instead; both must point at the same release.

5. **Regenerate the lockfile.** Run `blood pkg update` and review the diff. The
   commit and `ref` of every `.Blood` dependency should move to the new tag.
   Dependencies appearing or disappearing, a package `version` changing, or a
   `caps` list widening are findings that need investigation, not noise.

6. **Preview the upstream migration.** Run the rewrite in preview mode before
   applying it:

   ```sh
   export BLOOD_TOOLCHAIN=local
   blood rewrite --to <new> --from <old>
   ```

   Run it only after the lockfile has been regenerated; before that it stops
   with a lockfile error. Apply the rewrite only after the preview has been
   reviewed:

   ```sh
   blood rewrite --to <new> --from <old> --apply
   ```

7. **Verify the lockfile is stable.** Run `blood pkg fetch` and confirm it does
   not modify `package.lock`:

   ```sh
   blood pkg fetch
   git diff --exit-code -- package.lock
   ```

   While the upgrade is still uncommitted, `git diff --exit-code` reports a
   difference against the committed old lockfile. Compare the lockfile before
   and after the fetch instead, for example by copying it first and running
   `cmp`.

8. **Build and test.** Run the checks from the README in order:

   ```sh
   bash scripts/build.sh
   blood --frozen check
   blood --frozen lint
   blood --frozen test --engine native --timeout 20
   ```

   Watch for new `advice`-level lint findings. They do not fail the run, but a
   new one that was not present on the previous toolchain is a signal that the
   linter changed behavior.

9. **Verify all release platforms before the first release.** PR and `main`
   CI runs verify Linux x86-64 only. Add the `verify` label to
   the upgrade PR to also verify natively on Linux aarch64 and macOS arm64.
   The Linux aarch64 build installs the compiler through the pinned installer
   rather than the setup action, so this is the only way to exercise that
   path before a release. Packaging and publishing run only on a tag; a failed
   platform build blocks publishing. See [RELEASING.md](RELEASING.md) for
   recovery.

## What moved between 0.0.25 and 0.0.26

No application or test source changes were needed. The migration preview
reported `0 files would change`, and the build, check, lint, and all 14 native
tests passed on the new toolchain.

The toolchain pin, the README prerequisite, the CI action pin, and all seven
locked dependencies moved to release commit
`5e39bf1df33b6f948a10ad29dc8060682bf0233d`. The lockfile diff changed only
commits and content hashes; no dependency edge, capability grant, or package
version changed.

The compatibility review covered the published breaking changes that could
reach this server:

- `http.ClientError.status` returns `None` for status-less response errors.
  `src/api.blood` discards the error value, so no call site reads it.
- The `ClientReactorCore` and `Duplex` APIs changed. The server does not use
  them.
- The `{ CONST }` pattern shorthand always binds a local. The server does not
  use that form.
- `??` checks its fallback against the widened join type. The server uses `??`
  in `src/main.blood` and `src/ops.blood`; the build and tests confirmed those
  call sites still compile and behave.

## Sources

- Blood releases: `https://github.com/anomalyco/blood/releases`
- Upgrade notes and API diff for each release are attached to the release as
  `UPGRADE.md` and `api-diff.txt`.
