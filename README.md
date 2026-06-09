# 🌿 Projeto Grow — Módulo IoT (Cabine Híbrida: Espaço ↔ Terra)
**Global Solution FIAP 2026/1 — 4º Ano Engenharia de Software**

> **MVP de um sistema de suporte de vida biorregenerativo e modular.** O **Grow** foi concebido para operar em ambientes de eventos climáticos extremos, desertos alimentares urbanos (ex: Heliópolis) e futuras missões espaciais (Base Lunar Artemis).

---

## 🎯 O Módulo IoT (Parte 6)
Este repositório é **exclusivamente dedicado à arquitetura de Internet of Things (IoT) e Simulação** do projeto Grow. 

O sistema monitora continuamente o microclima fechado da cabine. A nossa arquitetura é composta por três camadas principais:
1. **Simulador de Sensores (Edge):** Script Python que gera telemetria realista e eventos probabilísticos (como detecção de pragas via Visão IA).
2. **Mensageria (MQTT):** Broker Mosquitto responsável por rotear os dados em tempo real através do protocolo padrão da indústria IoT.
3. **Painel de Monitoramento (Web Dashboard):** Aplicação Flask responsiva em *Dark Mode*, atuando como o Centro de Comando para visualização dos gráficos (Chart.js) e alertas automáticos.

---

## 🏗️ Estrutura do Repositório IoT

```text
/
├── iot/                      # Módulo Principal de IoT
│   ├── app_web.py            # Servidor Flask (Backend Web) que consome MQTT em background
│   ├── simulador_cabine.py   # Simulador de sensores Python (Publica telemetria em MQTT)
│   ├── requirements.txt      # Dependências Python (Flask, paho-mqtt, numpy)
│   └── templates/            # Frontend do Painel Web (HTML + Chart.js + Bootstrap)
├── mosquitto/                # Configurações do Broker MQTT (mosquitto.conf)
└── docker-compose.yml        # Orquestração para iniciar o Broker MQTT localmente
```
*(Nota: Os módulos de Banco de Dados, API REST e Mobile encontram-se em outros repositórios do ecossistema Grow).*

---

## 🚀 Como Executar o Projeto IoT

### 1. Iniciar o Broker MQTT
Certifique-se de ter o [Docker](https://www.docker.com/) instalado. Na raiz do projeto, abra o terminal e inicie o serviço do Mosquitto:
```bash
docker-compose up -d mosquitto
```
*(Caso já tenha o Mosquitto instalado nativamente na sua máquina, este passo não é necessário, o serviço em background usará a porta 1883).*

### 2. Preparar o Ambiente Python
Você precisa do Python 3.11+. Instale as bibliotecas necessárias:
```bash
pip install -r iot/requirements.txt
```

### 3. Iniciar o Painel de Monitoramento (Web Dashboard)
Abra um terminal e inicie o servidor Web interativo:
```bash
python iot/app_web.py
```
> 👉 Acesse no seu navegador: **http://localhost:5000**

### 4. Iniciar o Simulador de Sensores
Em um novo terminal, inicie o simulador. Você pode escolher qual cabine deseja simular através do argumento `--cabin-id` (1 = Heliópolis, 2 = Base Lunar Artemis):
```bash
# Simular a telemetria da cabine espacial
python iot/simulador_cabine.py --cabin-id 2
```
*Dica: Você também pode acelerar o tempo da simulação passando `--speed 60`.*

---

## 📊 Sensores Simulados e Regras de Negócio

| Sensor | Medição | Lógica de Simulação | Limites Seguros | Risco (Evento Extremo) |
|---|---|---|---|---|
| **Temperatura** (`temp_ar`) | Clima Interno | Senoidal 22 ±4°C (dia/noite) | 18 a 30 °C | Falha de isolamento térmico |
| **Umidade** (`umid_solo`) | Retenção Hídrica | Decai 0,5%/ciclo; irriga aos 30% | 35 a 90 % | Risco de estresse hídrico severo |
| **pH** (`ph`) | Solução Nutritiva | Aleatório estreito (5,8 a 6,5) | 5,5 a 7,0 | Bloqueio de nutrientes |
| **Luz** (`luminosidade`) | Fotoperíodo | 16h ON (18k lux) / 8h OFF | 100 a 30k lux | Apagão energético (Painéis Solares) |
| **CO₂** (`co2`) | Qualidade do Ar | Fotossíntese (cai de dia, sobe à noite) | 400 a 1500 ppm | Toxicidade severa para a tripulação |
| **Câmera** (`camera_visao`)| Visão IA | Alterna ativamente (1% de chance de praga) | Área Limpa | Risco de Perda Total da Safra |