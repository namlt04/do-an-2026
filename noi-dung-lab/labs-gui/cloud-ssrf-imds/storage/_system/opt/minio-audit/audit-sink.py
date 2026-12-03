#!/usr/bin/env python3
"""
audit-sink - thu nhan audit webhook cua MinIO va ghi ra file de CHAM DIEM.
MinIO duoc cau hinh gui moi su kien API (ke ca GetObject) toi http://127.0.0.1:9100/audit.
Moi su kien ghi 1 dong JSON vao AUDIT_LOG. Grader grep file nay de xac nhan sinh vien
that su da tai flag.txt tu bucket fin-reports bang credential danh cap (Chang 3).

Dung thu vien chuan (http.server) nen khong can cai them goi. Chi lang nghe 127.0.0.1.
"""
import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer

AUDIT_LOG = os.environ.get("AUDIT_LOG", "/home/ubuntu/minio_audit.log")
SINK_PORT = int(os.environ.get("SINK_PORT", "9100"))


class Handler(BaseHTTPRequestHandler):
    def _ok(self):
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(b"ok\n")

    def do_GET(self):
        self._ok()

    def do_POST(self):
        try:
            length = int(self.headers.get("Content-Length", 0))
            raw = self.rfile.read(length) if length else b""
            try:
                event = json.loads(raw.decode("utf-8", "replace"))
            except ValueError:
                event = {"raw": raw.decode("utf-8", "replace")}
            api = event.get("api") or {} if isinstance(event, dict) else {}
            summary = {
                "time": event.get("time") if isinstance(event, dict) else None,
                "api_name": api.get("name"),
                "bucket": api.get("bucket"),
                "object": api.get("object"),
                "status": api.get("statusCode"),
                "remotehost": event.get("remotehost") if isinstance(event, dict) else None,
            }
            with open(AUDIT_LOG, "a") as f:
                f.write(json.dumps(summary) + "\n")
        except Exception:
            pass
        # Luon tra 200 de khong lam MinIO loi vi webhook that bai.
        self._ok()

    def log_message(self, *args):
        return  # im lang


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", SINK_PORT), Handler).serve_forever()
