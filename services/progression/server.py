"""Loopback-only authenticated trusted-authority channel. Run as a separate process."""
import argparse
import hmac
import json
import os
import socketserver
from store import Store, text

FIELDS = {"profile":{"owner"},"commit":{"owner","op","type","payload","expected","profile","receipt"},"redeem":{"ticket","scope"}}

class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        self.connection.settimeout(3)
        try:
            line = self.rfile.readline(1048577)
            if len(line) > 1048576 or not line.endswith(b"\n"): raise ValueError("request_size")
            request = json.loads(line, parse_constant=lambda _: (_ for _ in ()).throw(ValueError("number")))
            if not isinstance(request,dict) or set(request) != {"token","method","args"} or not text(request["token"]) or not hmac.compare_digest(request["token"],self.server.token): raise ValueError("unauthorized")
            method, args = request["method"], request["args"]
            if not isinstance(method,str) or method not in FIELDS or not isinstance(args,dict) or set(args) != FIELDS[method]: raise ValueError("schema")
            with_store = Store(self.server.path)
            try:
                value = getattr(with_store,method)(**args)
            finally:
                with_store.close()
            response = {"ok":True, {"profile":"profile","commit":"receipt","redeem":"owner"}[method]:value}
        except (ValueError,TypeError,KeyError,json.JSONDecodeError):
            response = {"ok":False,"reason":"request_rejected"}
        except Exception:
            response = {"ok":False,"reason":"storage_failure"}
        self.wfile.write((json.dumps(response,allow_nan=False)+"\n").encode())
        self.wfile.flush()

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--db",required=True)
    parser.add_argument("--port",type=int,default=0)
    args = parser.parse_args()
    token = os.environ.get("AETHERHUNT_AUTHORITY_TOKEN","")
    if len(token) < 32 or len(token)>160: raise SystemExit("Authority credential required in environment")
    Store(args.db).close()  # refuse corrupt/newer/migration failure before listener
    with socketserver.TCPServer(("127.0.0.1",args.port),Handler) as server:
        server.token,server.path = token,args.db
        print("READY",server.server_address[1],flush=True)
        server.serve_forever()
