# Changelog

All notable changes to `http` are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning follows [Semantic Versioning](https://semver.org/) — see
[RELEASING.md](RELEASING.md) for how a release is cut. This package
versions independently of other AeonCoreX-Lab packages.

**How this file is used:** entries go under `[Unreleased]` *as the work
happens* — in the same commit or PR as the change, not reconstructed
afterward. At release time `scripts/cut-release.sh` moves `[Unreleased]`'s
content under the new version heading and generates the GitHub release
body from it. An empty `[Unreleased]` at release time fails the release
preflight, so keep it current.

Group entries under `Added`, `Changed`, `Fixed`, `Removed`, or `Security`
(omit sections that don't apply). A `Known gaps` section may follow when a
release ships with limitations worth stating plainly.

## [Unreleased]

## [0.1.1] - 2026-12-12

### Added

- New helpers in 0.1.1: `xhttp_is_retryable_status` and companions (see API docs),
  verified with the current XPhage 0.1.1 compiler.
- CI and release workflows now use the official
  `xphage-lang/setup-xphage@v1` GitHub Action.
- Fixed consumer compilation with XPhage 0.1.1: the `task`
  module is linked before `net` in every module that uses it.
- This release is published to Spore with an Ed25519 signature
  (signed publish); consumers verify it before download.


## [0.1.0] - 2026-12-11

The first release of `http`, an ergonomic HTTP/HTTPS client for the
[XPhage](https://github.com/xphage-lang/XPhage) programming language,
published by AeonCoreX-Lab. It wraps the standard library `net` module —
sockets, TLS with certificate verification on by default, chunked decoding —
and removes the per-caller plumbing: full URLs instead of host/port/path
triples, headers without string surgery, JSON in one call.

### Added

- Full-URL client: `xhttp_get`, `xhttp_post`, `xhttp_put`, `xhttp_patch`,
  `xhttp_delete`, `xhttp_head`, `xhttp_get_headers`, and the general
  `xhttp_request(method, url, headers, body)` dispatching HTTP/HTTPS by
  scheme. Any status is `Ok`; failures are `Err(IoError)`.
- JSON helpers: `xhttp_get_json` (2xx required), `xhttp_post_json`,
  `xhttp_post_json_value`, `xhttp_response_json`; plus `xhttp_get_text`
  returning the body only on 2xx.
- Header construction: `xhttp_headers`, `xhttp_add_header` (copying),
  `xhttp_bearer_header`, `xhttp_basic_auth_header` with bundled
  `xhttp_base64_encode`, and case-insensitive response lookup.
- Status classification: class/predicate helpers, extended
  `xhttp_status_text`, and opt-in `xhttp_ensure_success`.
- URL parsing into `XHttpUrl` (hostnames, IPv4, bracketed IPv6, ports,
  query, fragment stripping; userinfo and other malformed forms rejected),
  percent-encoding and query-string building.
- Tri-modular layout: pure-logic `.xh` modules (`url`, `headers`, `status`,
  `lib`), a beginner single-file `.xp` example, and a split `.xh` + `.xp0`
  modular example.
- Value-checked test suite: offline pure-logic checks plus real loopback
  exchanges against a local echo server.
- Documentation: README, `docs/getting-started.md`, `docs/api.md`, wired
  into the manifest `[docs]` section for the Spore package page.

### Known gaps

- No redirect following, cookies, connection reuse or streaming; one
  request, one response, `Connection: close`. Redirects are returned for
  the caller to inspect.
- Blocking I/O only (the language has no async/threads yet).
- Bodies are `str`, truncated at the first NUL byte (stdlib boundary).
- No insecure-TLS switch by design; the stdlib escape hatch stays explicit.
- CI runs on Linux (x86_64 + ARM64) and macOS arm64; Windows is not yet
  covered by CI for this package.
