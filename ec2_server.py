"""Runs the helpdesk backend on an EC2 instance.
Nginx (port 80) serves index.html and forwards /api/ requests to this small server (127.0.0.1:8000).
It turns each HTTP request into the same "event" the Lambda version receives, so lambda_function.py is reused as is.
"""
import json, os, sys, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qsl

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lambda_function as backend

LOCK = threading.Lock()  # the backend keeps one database connection per request, so handle one request at a time


class Handler(BaseHTTPRequestHandler):
    def handle_any(self):
        url = urlparse(self.path)
        length = int(self.headers.get("Content-Length") or 0)
        event = {
            "requestContext": {"http": {"method": self.command}},
            "rawPath": url.path,
            "headers": {k.lower(): v for k, v in self.headers.items()},
            "queryStringParameters": dict(parse_qsl(url.query)) or None,
            "body": self.rfile.read(length).decode("utf-8") if length else "",
        }
        try:
            with LOCK:
                res = backend.lambda_handler(event, None)
        except Exception as e:
            print("ERROR", repr(e), flush=True)
            res = {"statusCode": 500, "headers": {"Content-Type": "application/json"},
                   "body": json.dumps({"error": "Server error. Check the service log on the server."})}
        data = (res.get("body") or "").encode("utf-8")
        self.send_response(res["statusCode"])
        for k, v in (res.get("headers") or {}).items():
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_GET = do_POST = do_PATCH = do_DELETE = do_OPTIONS = handle_any

    def log_message(self, fmt, *args):
        print("%s %s" % (self.address_string(), fmt % args), flush=True)


if __name__ == "__main__":
    print("Helpdesk API listening on 127.0.0.1:8000", flush=True)
    ThreadingHTTPServer(("127.0.0.1", 8000), Handler).serve_forever()
