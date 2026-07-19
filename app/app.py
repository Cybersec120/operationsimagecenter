from flask import Flask, jsonify
import os
import socket

app = Flask(__name__)

APP_VERSION = os.environ.get("APP_VERSION", "dev")


@app.route("/")
def index():
    return jsonify({
        "message": "DevSecOps pipeline sample app",
        "version": APP_VERSION,
        "hostname": socket.gethostname(),
    })


@app.route("/health")
def health():
    # Liveness probe target
    return jsonify({"status": "ok"}), 200


@app.route("/ready")
def ready():
    # Readiness probe target — extend with real dependency checks (DB, cache, etc.)
    return jsonify({"status": "ready"}), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
