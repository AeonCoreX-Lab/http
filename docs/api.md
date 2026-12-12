# http API Reference

All public pulses are prefixed `xhttp_` (`httpx_` is the stdlib `net`
module's private-helper prefix; `http_` is its public surface). Link with
`~link "http"`; XPM merges every `src/*.xh`, so all modules below arrive
together. Responses are the stdlib `HttpResponse` forge
(`status: int`, `headers: str`, `body: str`) and failures are the stdlib
`IoError` (`kind: int`, `message: str`).

## Client (`src/lib.xh`)

| Pulse | Signature | Notes |
|---|---|---|
| `xhttp_request` | `(method: str, url: str, headers: Vec<str>, body: str) -> Result<HttpResponse, IoError>` | The general form. Method is case-insensitive; supported: GET POST PUT DELETE PATCH HEAD OPTIONS. Dispatches HTTP/HTTPS by scheme. |
| `xhttp_get` | `(url: str) -> Result<HttpResponse, IoError>` | Any status is `Ok`. |
| `xhttp_get_headers` | `(url: str, headers: Vec<str>) -> Result<HttpResponse, IoError>` | GET with extra header lines. |
| `xhttp_head` | `(url: str) -> Result<HttpResponse, IoError>` | |
| `xhttp_delete` | `(url: str) -> Result<HttpResponse, IoError>` | |
| `xhttp_post` | `(url: str, body: str, content_type: str) -> Result<HttpResponse, IoError>` | `content_type` of `""` sends no Content-Type. |
| `xhttp_put` | `(url: str, body: str, content_type: str) -> Result<HttpResponse, IoError>` | |
| `xhttp_patch` | `(url: str, body: str, content_type: str) -> Result<HttpResponse, IoError>` | |
| `xhttp_get_text` | `(url: str) -> Result<str, IoError>` | Body only, **2xx required**; non-2xx is `Err` naming the status. |
| `xhttp_get_json` | `(url: str) -> Result<Json, IoError>` | **2xx required**, then stdlib JSON parse. |
| `xhttp_post_json` | `(url: str, json_body: str) -> Result<HttpResponse, IoError>` | Sends JSON Content-Type/Accept. Any status is `Ok`. |
| `xhttp_post_json_value` | `(url: str, value: ref Json) -> Result<HttpResponse, IoError>` | Serialises a stdlib `Json` value. |
| `xhttp_response_json` | `(resp: HttpResponse) -> Result<Json, IoError>` | Parse a body as JSON, any status. Malformed body: `Err(invalid_input)` with parser message + position. |

Contracts: blocking I/O; HTTPS verifies against system CAs (no insecure
switch in this package); no redirect following, cookies, reuse or
streaming; bodies are `str` (truncated at the first NUL, inherited from
the stdlib).

## URL (`src/url.xh`)

```xphage
forge XHttpUrl {
    scheme: str   // "http" or "https"
    host: str     // hostname, IPv4, or bare IPv6 (no brackets)
    port: int     // explicit port or scheme default (80/443)
    path: str     // always starts with "/"
    query: str    // raw text after "?", "" when absent
    secure: bool  // true for https
}
```

| Pulse | Signature | Notes |
|---|---|---|
| `xhttp_parse_url` | `(url: str) -> Result<XHttpUrl, IoError>` | Absolute http/https only. Fragment stripped. Rejects: missing/other scheme, userinfo, empty host, spaces, port outside 1–65535. |
| `xhttp_url_target` | `(u: XHttpUrl) -> str` | Request target: `path` plus `?query` when present. |
| `xhttp_url_to_string` | `(u: XHttpUrl) -> str` | Rebuilds URL text; port always explicit, IPv6 re-bracketed. |
| `xhttp_percent_encode` | `(s: str) -> str` | One component; unreserved `[A-Za-z0-9-._~]` pass, other bytes `%XX` uppercase. Bytewise (UTF-8 safe). |
| `xhttp_query_pair` | `(name: str, value: str) -> str` | One encoded `name=value`. |
| `xhttp_build_query` | `(pairs: ref Vec<str>) -> str` | From raw `name=value` pairs; both sides encoded; a pair without `=` becomes a bare encoded name. |

## Headers (`src/headers.xh`)

Request headers are `Vec<str>` of `"Name: value"` lines. Do not add
`Host`, `Content-Length` or `Connection` — the builder adds those.

| Pulse | Signature | Notes |
|---|---|---|
| `xhttp_headers` | `() -> Vec<str>` | Empty list to build on. |
| `xhttp_header_line` | `(name: str, value: str) -> str` | One trimmed `"Name: value"` line. |
| `xhttp_add_header` | `(headers: ref Vec<str>, name: str, value: str) -> Vec<str>` | Copy with one line appended; original unchanged. |
| `xhttp_json_content_type` | `() -> str` | `"Content-Type: application/json"`. |
| `xhttp_accept_json` | `() -> str` | `"Accept: application/json"`. |
| `xhttp_bearer_header` | `(token: str) -> str` | `"Authorization: Bearer <token>"`. |
| `xhttp_base64_encode` | `(s: str) -> str` | RFC 4648 base64 with padding, over the text's bytes. |
| `xhttp_basic_auth_header` | `(user: str, password: str) -> str` | `"Authorization: Basic base64(user:password)"`. |
| `xhttp_response_header` | `(resp: HttpResponse, name: str) -> Option<str>` | Case-insensitive; first occurrence wins; `None` when absent. |
| `xhttp_response_content_type` | `(resp: HttpResponse) -> Option<str>` | The Content-Type, when sent. |

## Status (`src/status.xh`)

| Pulse | Signature | Notes |
|---|---|---|
| `xhttp_status_class` | `(status: int) -> int` | 1–5 for 1xx–5xx, 0 outside 100–599. |
| `xhttp_status_is_informational` | `(status: int) -> bool` | 1xx. |
| `xhttp_status_is_success` | `(status: int) -> bool` | 2xx. |
| `xhttp_status_is_redirect` | `(status: int) -> bool` | 3xx. |
| `xhttp_status_is_client_error` | `(status: int) -> bool` | 4xx. |
| `xhttp_status_is_server_error` | `(status: int) -> bool` | 5xx. |
| `xhttp_status_is_error` | `(status: int) -> bool` | 4xx or 5xx. |
| `xhttp_status_text` | `(status: int) -> str` | Reason phrase; unknown codes return `"Status"`. |
| `xhttp_response_is_success` | `(resp: HttpResponse) -> bool` | 2xx check on a response. |
| `xhttp_ensure_success` | `(resp: HttpResponse) -> Result<HttpResponse, IoError>` | `Ok(resp)` on 2xx, else `Err` naming status + reason (body not carried). |

## New in 0.1.1

- `xhttp_is_retryable_status` — see the source comments in `src/lib.xh` for the exact signature and semantics. Requires XPhage 0.1.1.
