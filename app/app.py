"""Campus Network Incident & Helpdesk API."""
import json
import os
from datetime import datetime, timezone
from pathlib import Path

from flask import Flask, jsonify, request

app = Flask(__name__)
DATA_FILE = Path(os.getenv("DATA_DIR", "/data")) / "incidents.json"

SEED = [
    {"id": "INC-001", "category": "wifi", "location": "Gedung A Lantai 2",
     "title": "Wi-Fi kampus sering terputus", "priority": "high", "status": "open"},
    {"id": "INC-002", "category": "lab-network", "location": "Lab Komputer 1",
     "title": "Beberapa PC tidak mendapat alamat IP", "priority": "medium", "status": "in_progress"},
    {"id": "INC-003", "category": "device", "location": "Ruang 301",
     "title": "Proyektor tidak terdeteksi", "priority": "low", "status": "resolved"},
]


def student():
    return {"name": os.getenv("STUDENT_NAME", "-"), "nim": os.getenv("STUDENT_ID", "-")}


def load_incidents():
    if DATA_FILE.exists():
        return json.loads(DATA_FILE.read_text(encoding="utf-8"))
    return list(SEED)


def save_incidents(items):
    tmp = DATA_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(items, indent=2), encoding="utf-8")
    tmp.replace(DATA_FILE)


@app.get("/")
def index():
    return jsonify(service="campus-helpdesk-api", student=student(),
                   endpoints=["/healthz", "/api/incidents"])


@app.get("/healthz")
def healthz():
    return jsonify(status="ok", time=datetime.now(timezone.utc).isoformat())


@app.get("/api/incidents")
def list_incidents():
    items = load_incidents()
    return jsonify(student=student(), total=len(items), incidents=items)


@app.post("/api/incidents")
def create_incident():
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return jsonify(error="body harus berupa JSON object"), 400
    fields = ("category", "location", "title")
    missing = [f for f in fields if not str(body.get(f, "")).strip()]
    if missing:
        return jsonify(error="field wajib kosong", missing=missing), 400
    items = load_incidents()
    item = {"id": f"INC-{len(items) + 1:03d}",
            **{f: str(body[f]).strip()[:200] for f in fields},
            "priority": str(body.get("priority", "medium"))[:20], "status": "open"}
    items.append(item)
    save_incidents(items)
    return jsonify(item), 201
