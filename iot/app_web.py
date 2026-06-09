import json
import threading
from collections import deque
from datetime import datetime

import paho.mqtt.client as mqtt
from flask import Flask, jsonify, render_template

# ── Configuração — altere aqui se necessário ──────────────────
BROKER_HOST   = "localhost"   # endereço do Mosquitto
BROKER_PORT   = 1883
HISTORICO_MAX = 15            # pontos por gráfico

# Mapeamento cabin_id → metadados (adicione cabines conforme necessário)
CABINES = {
    "1": {"nome": "Heliópolis-01",      "tipo": "terrestre", "badge": "🌱 Módulo Urbano"},
    "2": {"nome": "Lunar-Base-Artemis", "tipo": "espacial",  "badge": "🚀 Módulo Lunar"},
}

# ── Thresholds por sensor ─────────────────────────────────────
THRESHOLDS = {
    "temp_ar":      {"min": 18.0, "max": 30.0,   "unit": "°C",  "label": "Temperatura"},
    "umid_solo":    {"min": 35.0, "max": 90.0,   "unit": "%",   "label": "Humidade Solo"},
    "ph":           {"min":  5.5, "max":  7.0,   "unit": "pH",  "label": "pH Solução"},
    "luminosidade": {"min": 100,  "max": 30000,  "unit": "lux", "label": "Luminosidade"},
    "co2":          {"min": 400,  "max": 1500,   "unit": "ppm", "label": "CO₂"},
}

# ── Estado global ─────────────────────────────────────────────
app = Flask(__name__)

# Último valor recebido por sensor
estado = {
    k: {"value": None, "ts": "--", "status": "aguardando"}
    for k in list(THRESHOLDS.keys()) + ["camera_visao"]
}
estado["camera_visao"].update({"detected": None, "confidence": None})

# Histórico para gráficos (deque circular)
historico    = {k: deque(maxlen=HISTORICO_MAX) for k in THRESHOLDS}
historico_ts = deque(maxlen=HISTORICO_MAX)

# Fila de alertas (mais recente primeiro)
alertas = deque(maxlen=30)

# Cabine activa (detectada pelo último tópico recebido)
cabin_ativo = {"id": None}

lock = threading.Lock()


# ── Helpers ───────────────────────────────────────────────────
def avaliar_status(sensor_type, value):
    thr = THRESHOLDS.get(sensor_type)
    if not thr:
        return "ok"
    return "alerta" if (value < thr["min"] or value > thr["max"]) else "ok"


# ── Callbacks MQTT ────────────────────────────────────────────
def on_connect(client, userdata, flags, rc):
    if rc == 0:
        client.subscribe("cabin/+/sensor/+")
        print(f"[MQTT] Conectado a {BROKER_HOST}:{BROKER_PORT} — subscrito em cabin/+/sensor/+")
    else:
        print(f"[MQTT] Falha na conexão — código {rc}")


def on_disconnect(client, userdata, rc):
    if rc != 0:
        print(f"[MQTT] Desconectado (rc={rc})")


def on_message(client, userdata, msg):
    parts = msg.topic.split("/")
    if len(parts) < 4:
        return

    cabin_id    = parts[1]
    sensor_type = parts[3]

    try:
        data = json.loads(msg.payload.decode())
    except Exception:
        return

    value  = data.get("value", 0)
    ts_raw = data.get("ts", "")
    ts     = ts_raw[11:19] if len(ts_raw) >= 19 else datetime.now().strftime("%H:%M:%S")

    with lock:
        cabin_ativo["id"] = cabin_id

        if sensor_type == "camera_visao":
            praga = data.get("detected", "nenhuma")
            conf  = data.get("confidence", 1.0)
            if value > 0.0:
                # Praga detectada
                estado["camera_visao"].update({
                    "value":      value,
                    "ts":         ts,
                    "status":     "critico",
                    "detected":   praga,
                    "confidence": conf,
                })
                alertas.appendleft({
                    "ts":     ts,
                    "nivel":  "CRÍTICO",
                    "msg":    f"Praga detectada: {praga} — confiança {conf:.0%}",
                    "sensor": "camera_visao",
                })
            else:
                # Área limpa — restaura para ok
                estado["camera_visao"].update({
                    "value":      "Área Limpa",
                    "ts":         ts,
                    "status":     "ok",
                    "detected":   None,
                    "confidence": None,
                })

        elif sensor_type in estado:
            status = avaliar_status(sensor_type, value)
            estado[sensor_type].update({"value": value, "ts": ts, "status": status})

            if sensor_type in historico:
                historico[sensor_type].append(round(value, 2))
                historico_ts.append(ts)

            if status == "alerta":
                thr = THRESHOLDS[sensor_type]
                d   = "BAIXO" if value < thr["min"] else "ALTO"
                alertas.appendleft({
                    "ts":     ts,
                    "nivel":  "AVISO",
                    "msg":    f"{thr['label']} {d}: {value:.2f} {thr['unit']}",
                    "sensor": sensor_type,
                })


# ── MQTT em background ────────────────────────────────────────
def iniciar_mqtt():
    client = mqtt.Client(client_id="painel-web", protocol=mqtt.MQTTv311)
    client.on_connect    = on_connect
    client.on_disconnect = on_disconnect
    client.on_message    = on_message
    try:
        client.connect(BROKER_HOST, BROKER_PORT, keepalive=60)
        client.loop_start()   # thread de rede separada — não bloqueia o Flask
    except ConnectionRefusedError:
        print(f"[MQTT] Broker não acessível em {BROKER_HOST}:{BROKER_PORT}")
        print("  → Inicie o Mosquitto: mosquitto  ou  docker-compose up -d mosquitto")


# ── Rotas Flask ───────────────────────────────────────────────
@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/dados")
def api_dados():
    with lock:
        cid   = cabin_ativo["id"]
        cabine_info = CABINES.get(cid, {"nome": f"Cabine {cid}", "tipo": "desconhecido", "badge": "📡 Desconhecido"}) if cid else None
        return jsonify({
            "sensores":     {k: dict(v) for k, v in estado.items()},
            "alertas":      list(alertas),
            "historico":    {k: list(v) for k, v in historico.items()},
            "historico_ts": list(historico_ts),
            "cabin_id":     cid,
            "cabine":       cabine_info,
        })


# ── Entry point ───────────────────────────────────────────────
if __name__ == "__main__":
    iniciar_mqtt()
    print("[WEB] Painel disponível em → http://localhost:5000")
    app.run(host="0.0.0.0", port=5000, debug=False, use_reloader=False)
