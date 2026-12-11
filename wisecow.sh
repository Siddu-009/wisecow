
#!/usr/bin/env bash

set -e

SRVPORT=4499

prerequisites() {
    for cmd in fortune cowsay python3; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo "Missing prerequisite: $cmd"
            exit 1
        fi
    done
}

prerequisites

echo "Wisecow server starting on port=$SRVPORT..."

exec python3 -u -c '
from http.server import BaseHTTPRequestHandler, HTTPServer
import subprocess

class WisecowHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            result = subprocess.run(
                ["cowsay", subprocess.check_output(
                    ["fortune"], text=True
                ).strip()],
                capture_output=True,
                text=True,
                check=True
            )

            body = (
                "<html><body><h2>Wisecow says:</h2><pre>"
                + result.stdout
                + "</pre></body></html>"
            ).encode("utf-8")

            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(body)

        except Exception as error:
            self.send_error(500, str(error))

    def log_message(self, format, *args):
        print(format % args, flush=True)

HTTPServer(("0.0.0.0", 4499), WisecowHandler).serve_forever()
'
