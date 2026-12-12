# Releasing `http`

This package versions independently: its own `VERSION` file, its own
`CHANGELOG.md`, its own `v<version>` tags, its own GitHub Releases. Nothing
here is coupled to the version of any other AeonCoreX-Lab package or of the
XPhage compiler (beyond `xphage_min` in `xpm.toml`).

## Before tagging

1. Make sure `CHANGELOG.md`'s `[Unreleased]` section describes the release.
   Empty means the release preflight fails — by design.
2. Set `VERSION` and `xpm.toml`'s `[package] version` to the new version
   (they must agree with the tag; preflight checks both).
3. Run the tests against the latest official XPhage release:

   ```sh
   sh tests/run_tests.sh
   ```

4. Commit everything; the tree must be clean for `xpm publish` later.

## Cut the release

```sh
git tag v<version>
git push origin v<version>
```

The release workflow (`.github/workflows/release.yml`) then:

1. **Preflight** — tag matches `VERSION` and `xpm.toml`; release notes are
   extracted from `CHANGELOG.md`'s `[Unreleased]` by
   `scripts/cut-release.sh` (empty `[Unreleased]` fails here, in seconds).
2. **Test** — the suite runs against the latest official XPhage release
   archive, downloaded from `xphage-lang/XPhage` and verified against its
   `SHA256SUMS` by `the official xphage-lang/setup-xphage@v1 action` (fail-loud, no fallback).
3. **Archive** — a platform-independent source archive
   `http-<version>.tar.gz` (this is a source package; there is no binary
   to build per platform) plus `SHA256SUMS`.
4. **Release** — a GitHub Release titled `http v<version>` with the
   changelog body and the archive + `SHA256SUMS` attached. Re-running the
   workflow manually with an existing tag refreshes assets/notes in place.
5. **Changelog bump** — `[Unreleased]` is moved under the version heading
   and committed back to the default branch by the workflow.

## Publish to Spore

After the GitHub Release exists, publish the registry entry with XPM
(manual maintainer approval on the Spore side; no auto-merge):

```sh
xpm publish
```

## CI

`.github/workflows/ci.yml` runs the test suite on Linux x86_64, Linux
ARM64 and macOS arm64 on every push/PR to `main`, always against the
latest official XPhage release (checksum-verified), never a from-source
seed build.
