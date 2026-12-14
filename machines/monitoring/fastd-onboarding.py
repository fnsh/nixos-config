import json
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg

MAX_BODY = 16 * 1024
DATABASE = "dbname=nodes"
INSERT = """
INSERT INTO node_keys (node_id, fastd_pubkey, device) VALUES (%s, %s, %s)
ON CONFLICT DO NOTHING
"""
SELECT = """
SELECT approved FROM node_keys WHERE node_id = %s AND fastd_pubkey = %s
"""
NODE_ID = re.compile("[0-9a-f]{12}")
PUBKEY = re.compile("[0-9a-f]{64}")
DEVICE = re.compile("[a-z0-9+.-]{1,128}")


def matches(pattern, value):
    return isinstance(value, str) and pattern.fullmatch(value)


def parse(body):
    try:
        report = json.loads(body)
    except (ValueError, RecursionError):
        return None
    if not isinstance(report, dict):
        return None
    node_id = report.get("node_id")
    key = report.get("fastd_pubkey")
    device = report.get("device")
    if not (matches(NODE_ID, node_id) and matches(PUBKEY, key)):
        return None
    if not (device is None or matches(DEVICE, device)):
        return None
    return node_id, key, device


class Handler(BaseHTTPRequestHandler):
    def log_message(self, format, *args):
        pass

    def do_POST(self):
        if self.path != "/report":
            return self.send_error(404)
        length = self.headers.get("Content-Length", "")
        if not length.isdecimal() or int(length) > MAX_BODY:
            return self.send_error(400, "Content-Length missing or too large")
        report = parse(self.rfile.read(int(length)))
        if report is None:
            return self.send_error(400, "invalid report")

        with psycopg.connect(DATABASE) as db:
            db.execute(INSERT, report)
            approved = db.execute(SELECT, report[:2]).fetchone()[0]

        body = json.dumps({"state": "known" if approved else "onboarding"})
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body.encode())


if __name__ == "__main__":
    address = ("127.0.0.1", int(sys.argv[1]))
    ThreadingHTTPServer(address, Handler).serve_forever()
