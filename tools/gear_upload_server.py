#!/usr/bin/env python3
"""Temporary helper server used while baking equipment overlay atlases.

It serves the Web export directory (/tmp/aetherfall_web_s22) and accepts:
  POST /__save?path=<repo-relative path>   -> write body bytes to the repo
  POST /__log                              -> append body text to /tmp/gear_gen.log
  POST /__item?id=<item>                   -> store gear metadata in godot/data/gear.json
Only paths under godot/assets/tex/gear/ and godot/data/gear.json are writable.
"""
import json
import os
import sys
import urllib.parse
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

ROOT = "/tmp/aetherfall_web_s22"
REPO = "/workspace/chats/8e81cf40e1ded60e6adf4166"
ALLOWED_PREFIX = ("godot/assets/tex/gear/", "godot/data/gear.json")


class H(SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=ROOT, **kw)

    def log_message(self, fmt, *args):
        pass

    def do_POST(self):
        u = urllib.parse.urlparse(self.path)
        q = urllib.parse.parse_qs(u.query)
        n = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(n) if n > 0 else b""
        if u.path == "/__log":
            with open("/tmp/gear_gen.log", "a") as f:
                f.write(body.decode("utf-8", "replace") + "\n")
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"ok")
            return
        if u.path == "/__item":
            gid = (q.get("id") or [""])[0]
            armor = (q.get("armor") or ["common"])[0]
            meta = json.loads(body.decode("utf-8"))
            out = os.path.join(REPO, "godot/data/gear.json")
            data = {}
            if os.path.exists(out):
                with open(out) as f:
                    data = json.load(f)
            meta["atlas"] = armor + "/" + gid
            data.setdefault(armor, {})
            data[armor][gid] = meta
            ordered = {a: {k: data[a][k] for k in sorted(data[a])} for a in sorted(data)}
            tmp = out + ".part"
            with open(tmp, "w") as f:
                f.write("{\n")
                armors = list(ordered)
                for ai, a in enumerate(armors):
                    f.write(" %s: {\n" % json.dumps(a))
                    keys = list(ordered[a])
                    for i, k in enumerate(keys):
                        f.write("  %s: %s%s\n" % (json.dumps(k), json.dumps(ordered[a][k], separators=(", ", ": ")), "," if i < len(keys) - 1 else ""))
                    f.write(" }%s\n" % ("," if ai < len(armors) - 1 else ""))
                f.write("}\n")
            os.replace(tmp, out)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"ok")
            return
        if u.path == "/__save":
            rel = (q.get("path") or [""])[0]
            rel = os.path.normpath(rel).replace("\\", "/")
            if rel.startswith("..") or not rel.startswith(ALLOWED_PREFIX):
                self.send_response(403)
                self.end_headers()
                return
            dest = os.path.join(REPO, rel)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            tmp = dest + ".part"
            with open(tmp, "wb") as f:
                f.write(body)
            os.replace(tmp, dest)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"saved %d" % len(body))
            return
        self.send_response(404)
        self.end_headers()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 3001
    ThreadingHTTPServer(("0.0.0.0", port), H).serve_forever()
