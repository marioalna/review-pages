import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer

path = sys.argv[1]
port = int(sys.argv[2])
allowed = set(sys.argv[3:])


def read():
    try:
        return json.load(open(path))
    except (FileNotFoundError, ValueError):
        return {}


class Handler(BaseHTTPRequestHandler):
    def _allowed(self):
        origin = self.headers.get("Origin")
        return origin is None or not allowed or origin in allowed

    def _head(self, code=200):
        self.send_response(code)
        origin = self.headers.get("Origin")
        if origin and self._allowed():
            self.send_header("Access-Control-Allow-Origin", origin)
            self.send_header("Vary", "Origin")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.send_header("Content-Type", "application/json")
        self.end_headers()

    def do_OPTIONS(self):
        self._head()

    def do_GET(self):
        if not self._allowed():
            return self._head(403)
        self._head()
        self.wfile.write(json.dumps(read()).encode())

    def do_POST(self):
        if not self._allowed():
            return self._head(403)
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
        state = read()
        state.update(body)
        with open(path, "w") as out:
            json.dump(state, out, ensure_ascii=False, indent=1)
        self._head()
        self.wfile.write(b"{}")

    def log_message(self, *args):
        pass


server = HTTPServer(("127.0.0.1", port), Handler)
print("review-pages: saving notes to %s, listening on http://127.0.0.1:%s" % (path, port), flush=True)
server.serve_forever()
