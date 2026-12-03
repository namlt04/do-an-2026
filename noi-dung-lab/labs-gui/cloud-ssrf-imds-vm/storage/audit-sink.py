#!/usr/bin/env python3
"""
audit-sink - thu nhan audit webhook cua MinIO va ghi ra file de CHAM DIEM.
MinIO duoc cau hinh gui moi su kien API (ke ca GetObject) toi http://127.0.0.1:9100/audit.
Moi su kien duoc ghi 1 dong JSON vao AUDIT_LOG. Grader se grep file nay de xac nhan
sinh vien that su da tai flag.txt tu bucket fin-reports bang credential danh cap.

Chi lang nghe 127.0.0.1 (noi bo VM storage) - sinh vien khong truy cap/khong sua duoc.
"""
import json
import os

from flask import Flask, Response, request

AUDIT_LOG = os.environ.get("AUDIT_LOG", "/opt/minio-audit/access.log")
SINK_PORT = int(os.environ.get("SINK_PORT", "9100"))

app = Flask(__name__)


@app.route("/audit", methods=["POST"])
def audit():
    try:
        event = request.get_json(force=True, silent=True)
        if event is None:
            event = {"raw": request.get_data(as_text=True)}
        # Rut gon vai truong hay dung cho grading, nhung van luu nguyen event.
        api = (event.get("api") or {}) if isinstance(event, dict) else {}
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
        # Khong duoc lam MinIO loi vi webhook that bai -> luon tra 200.
        pass
    return Response("ok\n", status=200, mimetype="text/plain")


@app.route("/healthz")
def healthz():
    return Response("ok\n", status=200, mimetype="text/plain")


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=SINK_PORT)
