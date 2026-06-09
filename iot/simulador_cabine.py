# -*- coding: utf-8 -*-
"""
Simulador de Sensores IoT — Cabine Autossuficiente de Cultivo
Global Solution FIAP 2026/1 — Parte 6 (IoT)

Uso:
    python simulador_cabine.py
    python simulador_cabine.py --cabin-id 2
    python simulador_cabine.py --broker 192.168.1.5
    python simulador_cabine.py --interval 2 --speed 60
"""

import argparse
import json
import math
import random
import time
from datetime import datetime, timezone

import paho.mqtt.client as mqtt

def parse_args():
    parser = argparse.ArgumentParser(description="Simulador IoT — Cabine Autossuficiente de Cultivo")
    parser.add_argument("--cabin-id", type=int,   default=1,    help="ID da cabine (padrão: 1)")
    parser.add_argument("--broker",   type=str,   default="localhost", help="Endereço do broker MQTT (padrão: localhost)")
    parser.add_argument("--port",     type=int,   default=1883, help="Porta do broker (padrão: 1883)")
    parser.add_argument("--interval", type=float, default=5.0,  help="Segundos entre ciclos (padrão: 5)")
    parser.add_argument("--speed",    type=float, default=10.0, help="Velocidade do relógio simulado em x (padrão: 10)")
    return parser.parse_args()

THRESHOLDS = {
    "temp_ar":      {"min": 18.0, "max": 30.0,   "critical_min": 10.0, "critical_max": 40.0,  "unit": "°C"},
    "umid_solo":    {"min": 35.0, "max": 90.0,   "critical_min": 20.0, "critical_max": 100.0, "unit": "%"},
    "ph":           {"min":  5.5, "max":  7.0,   "critical_min":  4.5, "critical_max":   8.0, "unit": "pH"},
    "luminosidade": {"min": 100,  "max": 30000,  "critical_min":    0, "critical_max": 50000, "unit": "lux"},
    "co2":          {"min": 400,  "max": 1500,   "critical_min":  300, "critical_max":  2000, "unit": "ppm"},
}

PRAGAS    = ["aphid", "whitefly", "thrips", "spider_mite"]
PRAGAS_PT = {"aphid": "pulgão", "whitefly": "mosca-branca", "thrips": "trips", "spider_mite": "ácaro-vermelho"}

def on_connect(client, userdata, flags, rc):
    if rc == 0:
        print(f"[MQTT] Conectado ao broker {userdata['broker']}:{userdata['port']}")
    else:
        print(f"[MQTT] Falha na conexão — código {rc}")

def on_disconnect(client, userdata, rc):
    if rc != 0:
        print(f"[MQTT] Desconectado (rc={rc}). Reconectando...")

def publish(client, cabin_id, sensor_type, value, extra=None):
    payload = {"value": round(value, 2), "ts": datetime.now(timezone.utc).isoformat()}
    if extra:
        payload.update(extra)

    topic = f"cabin/{cabin_id}/sensor/{sensor_type}"
    client.publish(topic, json.dumps(payload), qos=1)

    thr  = THRESHOLDS.get(sensor_type)
    flag = ""
    if thr:
        if value < thr["critical_min"] or value > thr["critical_max"]:
            flag = "  *** CRÍTICO ***"
        elif value < thr["min"] or value > thr["max"]:
            flag = "  [ALERTA]"
        unit = thr["unit"]
    else:
        unit = ""

    print(f"  {topic:<40} {value:>10.2f} {unit:<5}{flag}")

def hora_simulada(tick, interval_s, speed):
    return (tick * interval_s * speed % (24 * 3600)) / 3600

def run(args):
    state = {"umid_solo": 80.0, "co2": 1200.0, "tick": 0}

    client = mqtt.Client(
        client_id=f"simulador-cabine-{args.cabin_id}",
        protocol=mqtt.MQTTv311,
        userdata={"broker": args.broker, "port": args.port},
    )
    client.on_connect    = on_connect
    client.on_disconnect = on_disconnect

    print("=" * 62)
    print("  Simulador IoT — Cabine Autossuficiente de Cultivo")
    print("  Global Solution FIAP 2026/1")
    print("=" * 62)
    print(f"  Cabine ID : {args.cabin_id}")
    print(f"  Broker    : {args.broker}:{args.port}")
    print(f"  Intervalo : {args.interval}s  |  Velocidade: {args.speed}x")
    print("=" * 62)

    try:
        client.connect(args.broker, args.port, keepalive=60)
    except ConnectionRefusedError:
        print(f"\n[ERRO] Broker MQTT não acessível em {args.broker}:{args.port}.")
        print("  → Inicie o Mosquitto: mosquitto  (ou docker-compose up -d mosquitto)")
        return

    client.loop_start()
    time.sleep(0.5)

    try:
        while True:
            tick = state["tick"]
            hora = hora_simulada(tick, args.interval, args.speed)

            print(f"\n[Ciclo {tick:04d}] hora simulada = {hora:05.2f}h  |  {datetime.now().strftime('%H:%M:%S')}")
            print(f"  {'TÓPICO':<40} {'VALOR':>10} UNIT  STATUS")
            print("  " + "-" * 58)

            # Temperatura — senoidal 22 ±4 °C
            temp = 22 + 4 * math.sin((hora - 6) * math.pi / 12)
            publish(client, args.cabin_id, "temp_ar", temp)

            # Umidade do solo — decai 0,5%/ciclo, irriga em 30%
            state["umid_solo"] -= 0.5
            if state["umid_solo"] < 30.0:
                state["umid_solo"] = 80.0
                print("  >>> Irrigação automática ativada!")
            publish(client, args.cabin_id, "umid_solo", state["umid_solo"])

            # pH — variação estreita 5,8–6,5
            publish(client, args.cabin_id, "ph", random.uniform(5.8, 6.5))

            # Luminosidade — fotoperíodo 16h ON / 8h OFF
            lum = random.uniform(12000, 18000) if 6.0 <= hora < 22.0 else random.uniform(0, 80)
            publish(client, args.cabin_id, "luminosidade", lum)

            # CO2 — consumido no dia, restaurado à noite
            if 6.0 <= hora < 22.0:
                state["co2"] = max(400.0, state["co2"] - random.uniform(5, 15))
            else:
                state["co2"] = min(1500.0, state["co2"] + random.uniform(10, 25))
            publish(client, args.cabin_id, "co2", state["co2"])

            # Câmera / Visão IA — 1% de chance de detectar praga, 99% área limpa
            if random.random() < 0.01:
                praga = random.choice(PRAGAS)
                conf  = round(random.uniform(0.75, 0.95), 2)
                publish(client, args.cabin_id, "camera_visao", 1.0, extra={
                    "detected": praga, "name_pt": PRAGAS_PT[praga],
                    "confidence": conf, "img_url": f"http://sim/cabin{args.cabin_id}_{tick}.jpg",
                })
                print(f"\n  !!! PRAGA: {PRAGAS_PT[praga]} ({praga}) — confiança {conf:.0%}")
            else:
                publish(client, args.cabin_id, "camera_visao", 0.0, extra={
                    "detected": "nenhuma", "name_pt": "Área Limpa",
                    "confidence": 1.0, "img_url": "",
                })

            state["tick"] += 1
            time.sleep(args.interval)

    except KeyboardInterrupt:
        print("\n\n[SIM] Simulação encerrada.")
    finally:
        client.loop_stop()
        client.disconnect()

if __name__ == "__main__":
    run(parse_args())
