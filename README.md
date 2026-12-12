# http

An ergonomic HTTP/HTTPS client for the [XPhage](https://github.com/xphage-lang/XPhage)
programming language, published by [AeonCoreX-Lab](https://github.com/AeonCoreX-Lab)
on the [Spore](https://xphage-lang.github.io/Spore) registry.

The standard library's `net` module already does the hard parts — sockets,
TLS with certificate verification on by default, chunked transfer decoding.
What it asks of every caller is plumbing: split a URL into host/port/path by
hand, build a `Vec<str>` of header lines, remember which of
`http_request_full` / `https_request_full` matches the scheme. This package
is that plumbing, done once, over full URLs:

```xphage
~link "http"

pulse main() {
    probe xhttp_get("https://example.com/") {
        diverge Result.Ok(resp) -> {
            beam f"{resp.status} {xhttp_status_text(resp.status)}"
            beam resp.body
        }
        diverge Result.Err(e) -> {
            beam f"request failed ({io_error_kind_name(e.kind)}): {e.message}"
        }
    }
}
```

## Install

```sh
xpm add http
```

Then `~link "http"` in your program. Requires XPhage 0.1.0 or later.
No dependencies beyond the standard library (`net`, `json`, `string`, `io`,
`core`).

## What you get

- **Full-URL client** — `xhttp_get`, `xhttp_post`, `xhttp_put`,
  `xhttp_patch`, `xhttp_delete`, `xhttp_head`, and the general
  `xhttp_request(method, url, headers, body)`. HTTP or HTTPS is chosen from
  the URL scheme; HTTPS verifies certificates against the system CAs.
- **JSON in one call** — `xhttp_get_json(url)` returns a stdlib `Json`
  value; `xhttp_post_json(url, text)` and `xhttp_post_json_value(url, value)`
  send one. `xhttp_response_json(resp)` parses any response body.
- **Text in one call** — `xhttp_get_text(url)` returns just the body, and
  (deliberately unlike the stdlib `http_get`) only on a 2xx status.
- **Headers without string surgery** — `xhttp_headers()`,
  `xhttp_add_header(...)` (copying, so a shared base list stays intact),
  `xhttp_bearer_header(token)`, `xhttp_basic_auth_header(user, password)`
  with a bundled base64 encoder, and case-insensitive response lookup via
  `xhttp_response_header(resp, name)`.
- **Status helpers** — `xhttp_status_is_success / _redirect / _error`,
  `xhttp_status_class`, `xhttp_status_text` (more codes than the stdlib),
  and `xhttp_ensure_success(resp)` to opt into treating non-2xx as `Err`.
- **URL parsing and encoding** — `xhttp_parse_url` into an `XHttpUrl` forge
  (hostnames, IPv4, bracketed IPv6, explicit ports, query, fragment
  stripping), `xhttp_percent_encode`, and `xhttp_build_query` for query
  strings.

Public pulses are prefixed `xhttp_`: `httpx_` is already the stdlib `net`
module's private-helper prefix and `http_` is its public surface, so neither
was free to use.

Full reference: [docs/api.md](docs/api.md). Guided tour:
[docs/getting-started.md](docs/getting-started.md).

## Contracts and honest limitations

- **Any HTTP status is `Ok`.** A 404 is a successful exchange, exactly as in
  the stdlib. Only `xhttp_get_text` / `xhttp_get_json` require 2xx.
- **Failures are `Err(IoError)`** with the stdlib kind table
  (`connection_refused`, `host_not_found`, `tls_error`, `invalid_input`, …),
  never a bare `""` or a panic for an ordinary network error.
- **Blocking I/O.** XPhage has no async or threads yet; a request blocks the
  program until it completes or fails.
- **No redirect following, cookies, connection reuse, or streaming** in
  v0.1.0: one request, one response, `Connection: close`. A 3xx response is
  returned for you to inspect (its `Location` header included).
- **Bodies are `str`**, so a payload is truncated at the first NUL byte —
  the stdlib's current boundary, inherited unchanged. Binary bodies wait
  for a bytes type in the language.
- **No insecure-TLS switch.** Verification is always on. If you truly need
  unverified TLS against a local dev server, drop to the stdlib
  `https_request_insecure` explicitly so the choice is visible in your code.
- **URL userinfo is rejected** (`http://user@host/`): use an
  `Authorization` header instead. A scheme is required; bare hostnames are
  an `Err`, not a guess.

## Layer separation: how this package is built

XPhage has two architectures by design, and this package uses both.

**Beginner on-ramp (`.xp`).** A single file holds everything.
[examples/basic.xp](examples/basic.xp) is the whole program — link the
package, make a request, print the result. Start here.

**Tri-modular architecture (`.xh` / `.xui` / `.xp0`).** As a project grows,
code separates by layer:

| Layer | Extension | Holds | In this package |
|---|---|---|---|
| Logic | `.xh` | declarations, forges, pure pulses — no entry point, no execution | `src/url.xh`, `src/headers.xh`, `src/status.xh`, `src/lib.xh` |
| UI | `.xui` | Fusion UI components | not used — this package has no UI (Fusion UI is on the XPhage roadmap) |
| Execution | `.xp0` | the entry point and I/O | [examples/modular/main.xp0](examples/modular/main.xp0) |

The package itself is pure logic layer: four `.xh` modules, each with one
job — URL parsing/encoding, header construction, status classification, and
the client surface in `lib.xh` (merged last). XPM merges every `src/*.xh`
of a dependency, so consumers get all four from the single `~link "http"`.
The pure modules (`url`, `headers`, `status`) never touch a socket, which
is why most of the test suite runs offline with canned values.

[examples/modular/](examples/modular/) shows the split in a consumer
program: `report.xh` holds formatting/decision logic, `main.xp0` holds
only the entry point and printing. The same program as one `.xp` file is
`examples/basic.xp` — same language, two architectures, chosen by project
size rather than by capability.

## Tests

```sh
sh tests/run_tests.sh
```

Needs an XPhage compiler (`$XPHAGE_BIN` or `xphage` on `PATH`, with
`$XPHAGE_HOME` pointing at a tree containing `library/`). The suite is
value-checked: URL parsing/encoding, headers, base64 vectors, status
classification and JSON body parsing run offline; then, when `python3` is
available, a loopback echo server on 127.0.0.1 exercises real
`xhttp_get_text` / `xhttp_get_json` / `xhttp_post_json` exchanges, custom
request headers, and the 404 contract. Examples are compiled too, and the
modular example is run.

## Versioning and releases

This package versions independently of other AeonCoreX-Lab packages.
`VERSION` is the source of truth, `CHANGELOG.md` follows Keep a Changelog,
and pushing a `v<version>` tag runs the release workflow (preflight against
`VERSION` + changelog, source archive, `SHA256SUMS`, GitHub Release, then a
changelog-bump commit). See [RELEASING.md](RELEASING.md).

## License

AGPL-3.0. See [LICENSE](LICENSE).

Version 0.1.1 adds `xhttp_is_retryable_status` (see `docs/`), requires XPhage 0.1.1, is signed on Spore (Ed25519), and its CI uses the official `xphage-lang/setup-xphage@v1` action.
