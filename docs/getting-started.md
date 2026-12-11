# Getting Started with http

`http` is an ergonomic HTTP/HTTPS client for XPhage: full URLs in,
`Result<HttpResponse, IoError>` out, JSON and headers without plumbing.
It wraps the standard library `net` module, so TLS certificate
verification, chunked decoding and the `IoError` kind table are the
stdlib's, unchanged.

## Install

```sh
xpm add http
```

Requires XPhage 0.1.0 or later. Then link it:

```xphage
~link "http"
```

## Your first request

```xphage
~link "http"

pulse main() {
    probe xhttp_get("https://example.com/") {
        diverge Result.Ok(resp) -> {
            beam f"{resp.status} {xhttp_status_text(resp.status)}"
            beam resp.body
        }
        diverge Result.Err(e) -> {
            beam f"failed ({io_error_kind_name(e.kind)}): {e.message}"
        }
    }
}
```

Two contracts to internalise:

1. **Any status is `Ok`.** A 404 or 500 is a successful exchange; check
   `resp.status` (or use the helpers below). `Err` means the exchange
   itself failed — DNS, connection, TLS, malformed response, bad URL.
2. **Requests block.** There is no async in XPhage yet.

## Just the body, just the JSON

When you only want content and anything non-2xx is an error:

```xphage
probe xhttp_get_text("https://example.com/robots.txt") {
    diverge Result.Ok(text) -> { beam text }
    diverge Result.Err(e) -> { beam f"no text: {e.message}" }
}

probe xhttp_get_json("https://api.example.com/v1/status") {
    diverge Result.Ok(value) -> {
        probe json_get(value, "state") {
            diverge Option.Some(state) -> { beam json_stringify(state) }
            diverge Option.None -> { beam "no state field" }
        }
    }
    diverge Result.Err(e) -> { beam f"no json: {e.message}" }
}
```

`xhttp_get_json` returns the stdlib `Json` type, so `json_get`,
`json_as_string`, `json_len` and friends all apply.

## Sending data

```xphage
// JSON text, with Content-Type/Accept set for you:
probe xhttp_post_json("https://api.example.com/v1/items", "{\"name\":\"widget\"}") {
    diverge Result.Ok(resp) -> { beam f"created: {resp.status}" }
    diverge Result.Err(e) -> { beam e.message }
}

// A Json value, serialised for you:
atom payload = json_string("widget")
probe xhttp_post_json_value("https://api.example.com/v1/items", payload) {
    diverge Result.Ok(resp) -> { beam f"created: {resp.status}" }
    diverge Result.Err(e) -> { beam e.message }
}

// Any other body type:
probe xhttp_post("https://example.com/form", "a=1&b=2",
                 "application/x-www-form-urlencoded") {
    diverge Result.Ok(resp) -> { beam f"{resp.status}" }
    diverge Result.Err(e) -> { beam e.message }
}
```

`xhttp_put` and `xhttp_patch` mirror `xhttp_post`; `xhttp_delete` and
`xhttp_head` mirror `xhttp_get`.

## Headers and authentication

Headers are a `Vec<str>` of `"Name: value"` lines, built by copying so a
shared base list is never mutated:

```xphage
atom base = xhttp_add_header(xhttp_headers(), "Accept", "application/json")
atom authed = xhttp_add_header(base, "Authorization", "Bearer YOUR_TOKEN")
// or: xhttp_bearer_header("YOUR_TOKEN")
// or: xhttp_basic_auth_header("user", "password")

probe xhttp_get_headers("https://api.example.com/v1/me", authed) {
    diverge Result.Ok(resp) -> {
        probe xhttp_response_header(resp, "content-type") {
            diverge Option.Some(ct) -> { beam f"content-type: {ct}" }
            diverge Option.None -> { beam "no content-type sent" }
        }
    }
    diverge Result.Err(e) -> { beam e.message }
}
```

Do not add `Host`, `Content-Length` or `Connection` lines yourself; the
request builder adds them.

## Query strings

Build them encoded instead of concatenating raw user input:

```xphage
shadow pairs: Vec<str> = spawn Vec<str> { }
pairs.push("q=hello world")
pairs.push("page=2")
atom url = "https://api.example.com/search?" + xhttp_build_query(pairs)
// https://api.example.com/search?q=hello%20world&page=2
```

## Handling statuses deliberately

```xphage
probe xhttp_get(url) {
    diverge Result.Ok(resp) -> {
        if xhttp_status_is_success(resp.status) {
            beam resp.body
        } elif xhttp_status_is_redirect(resp.status) {
            // Redirects are not followed automatically in v0.1.0.
            probe xhttp_response_header(resp, "location") {
                diverge Option.Some(loc) -> { beam f"redirect to {loc}" }
                diverge Option.None -> { beam "redirect without Location" }
            }
        } else {
            beam f"HTTP {resp.status} {xhttp_status_text(resp.status)}"
        }
    }
    diverge Result.Err(e) -> { beam e.message }
}
```

Or opt into `Err` for non-2xx with `xhttp_ensure_success(resp)`.

## URLs

`xhttp_parse_url` accepts absolute `http://` / `https://` URLs with
hostnames, IPv4, bracketed IPv6, explicit ports, paths, queries and
fragments (stripped). A missing scheme, userinfo, an empty host, spaces,
or a port outside 1–65535 are `Err(invalid_input)` — never a guess.

## Where next

- [API Reference](api.md) — every pulse, grouped by module.
- `examples/basic.xp` in the repository — a complete single-file program.
- `examples/modular/` — the same idea split into `.xh` logic and `.xp0`
  execution layers.
