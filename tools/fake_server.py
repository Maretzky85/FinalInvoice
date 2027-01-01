#!/usr/bin/env python3
"""A stand-in for the feedback server, for tests: the contract of docs/feedback-server-prompt.md in memory. usage: tools/fake_server.py PORT; /_state shows what it has, /_fail/CODE makes the next answer that code, PUT /_tests gives it a test list without looking."""
import base64, json, re, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
notes, parts, lab, log, fail, tests = {}, {}, {}, [], [], []
class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, code, d=None):
        b = json.dumps(d).encode() if d is not None else b""
        self.send_response(code); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def guard(self, body=b""):
        log.append([self.command, self.path])
        if fail: return self.out(fail.pop())
        if self.path.split("?")[0] in ("/api/v1/lab", "/api/v1/tests"): return True if self.headers.get("X-Lab-Key") == "lab-key" and not self.headers.get("X-Api-Key") else self.out(401)
        if self.headers.get("X-Api-Key") != "test-key": return self.out(401)
        return True
    def do_PUT(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.path == "/_tests": tests[:] = [body]; return self.out(200)
        if self.guard() is not True: return
        rev = json.loads(body)["rev"]
        if tests and rev <= json.loads(tests[0])["rev"]: return self.out(409, {"error": "not newer"})
        tests[:] = [body]; self.out(200, {"rev": rev})
    def do_GET(self):
        t = re.fullmatch(r"/api/v1/tests(\?have=(\d+))?", self.path)
        if t:
            if self.guard() is not True: return
            new = tests and (not tests[0].startswith(b"{") or json.loads(tests[0]).get("rev", 9999) > int(t[2] or 0))
            self.send_response(200 if new else 204); self.send_header("Content-Length", str(len(tests[0]) if new else 0)); self.end_headers()
            return self.wfile.write(tests[0] if new else b"")
        m = re.fullmatch(r"/_fail/(\d+)", self.path)
        if m: fail.append(int(m[1]))
        self.out(200, {"notes": notes, "parts": parts, "lab": lab, "log": log})
    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if self.guard() is not True: return
        d = json.loads(body)
        if self.path in ("/api/v1/sessions", "/api/v1/lab"):
            for e in d["events"]:
                ok = isinstance(e[0], (int, float)) and re.fullmatch("[a-z_]{1,20}", e[1]) and len(e[2]) <= 20
                ok = ok and all(isinstance(v, (int, float, bool)) or isinstance(v, str) and len(v) <= 200 or isinstance(v, list) and len(v) <= 20 and all(isinstance(x, (int, float)) for x in v) for v in e[2].values())
                if not ok: return self.out(422)
            if len(body) > 256000 or len(d["events"]) > 3000 or not re.fullmatch(r"[0-9a-f]{32}", d["session"] ) or not re.fullmatch(r"[0-9a-f]{32}", d["install"]): return self.out(422)
            k = "%s %d" % (d["session"], d["part"]); box = lab if self.path.endswith("lab") else parts; old = k in box; box.setdefault(k, d); return self.out(200 if old else 201)
        if not re.fullmatch(r"[0-9a-f]{32}", d["id"]): return self.out(422)
        if d.get("picture"): d["picture"] = "jpg %d" % len(base64.b64decode(d["picture"], validate=True))
        old = d["id"] in notes; notes[d["id"]] = d; self.out(200 if old else 201, {"id": d["id"]})
    def do_DELETE(self):
        if self.guard() is not True: return
        m = re.fullmatch(r"/api/v1/installs/([0-9a-f]{32})/sessions", self.path)
        if m:
            for k in [k for k, d in parts.items() if d["install"] == m[1]]: del parts[k]
            return self.out(204)
        self.out(204) if notes.pop(self.path.split("/")[-1], None) else self.out(404, {"error": "not there"})
HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
