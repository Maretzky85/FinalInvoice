#!/usr/bin/env python3
"""A stand-in for the feedback server, for tests: the contract of docs/feedback-server-prompt.md in memory. usage: tools/fake_server.py PORT; /_state shows what it has, /_fail/CODE makes the next answer that code."""
import base64, json, re, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
notes, log, fail = {}, [], []
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, d=None):
        b = json.dumps(d).encode() if d is not None else b""
        self.send_response(code); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def guard(self, body=b""):
        log.append([self.command, self.path])
        if fail: return self.out(fail.pop())
        if self.headers.get("X-Api-Key") != "test-key": return self.out(401)
        return True
    def do_GET(self):
        m = re.fullmatch(r"/_fail/(\d+)", self.path)
        if m: fail.append(int(m[1]))
        self.out(200, {"notes": notes, "log": log})
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.guard() is not True: return
        d = json.loads(body)
        if not re.fullmatch(r"[0-9a-f]{32}", d["id"]): return self.out(422)
        if d.get("picture"): d["picture"] = "jpg %d" % len(base64.b64decode(d["picture"], validate=True))
        old = d["id"] in notes; notes[d["id"]] = d; self.out(200 if old else 201, {"id": d["id"]})
    def do_DELETE(self):
        if self.guard() is True: self.out(204 if notes.pop(self.path.split("/")[-1], None) else 404)
HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
