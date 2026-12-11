#!/usr/bin/env python3
"""Loopback test server for the http package tests.

Binds 127.0.0.1 on an ephemeral port, writes the port to the file
named by argv[1], then serves until killed. Test-only helper: the
package itself is pure XPhage; a second process is needed because
the client pulses block, so a single XPhage program cannot be both
ends of a full xhttp_get exchange.

Endpoints:
  GET  /hello    -> 200 text "hello from loopback"
  GET  /json     -> 200 {"msg":"loopback"}
  POST /echo     -> 201, body echoed, X-Echo: yes
  GET  /headers  -> 200, body is the X-Test request header value
  anything else  -> 404 "not here"
"""

import sys
from http.server import BaseHTTPRequestHandler, HTTPServer


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body, content_type="text/plain", extra=None):
        data = body.encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        for name, value in (extra or {}).items():
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/hello":
            self._send(200, "hello from loopback")
        elif self.path == "/json":
            self._send(200, '{"msg":"loopback"}', "application/json")
        elif self.path == "/headers":
            self._send(200, self.headers.get("X-Test", ""))
        else:
            self._send(404, "not here")

    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length).decode()
        if self.path == "/echo":
            self._send(201, body, "application/json", {"X-Echo": "yes"})
        else:
            self._send(404, "not here")

    def log_message(self, *args):
        pass


def main():
    port_file = sys.argv[1]
    server = HTTPServer(("127.0.0.1", 0), Handler)
    with open(port_file, "w") as fh:
        fh.write(str(server.server_address[1]))
    server.serve_forever()


if __name__ == "__main__":
    main()
