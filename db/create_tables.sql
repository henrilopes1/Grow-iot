-- ============================================================
-- Cabine Autossuficiente de Cultivo
-- Global Solution FIAP 2026/1 — Parte 1: Banco de Dados
-- ============================================================

CREATE DATABASE IF NOT EXISTS cabine_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE cabine_db;

CREATE TABLE IF NOT EXISTS users (
  id            INT          PRIMARY KEY AUTO_INCREMENT,
  name          VARCHAR(120) NOT NULL,
  email         VARCHAR(160) NOT NULL UNIQUE,
  password_hash VARCHAR(120) NOT NULL,
  role          ENUM('admin','operator','viewer') NOT NULL DEFAULT 'viewer',
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cabins (
  id           INT          PRIMARY KEY AUTO_INCREMENT,
  user_id      INT          NOT NULL,
  name         VARCHAR(120) NOT NULL,
  location     VARCHAR(255),
  type         ENUM('terrestre','espacial') NOT NULL DEFAULT 'terrestre',
  installed_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status       ENUM('active','maintenance','inactive') NOT NULL DEFAULT 'active',
  CONSTRAINT fk_cabins_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_cabins_user (user_id),
  INDEX idx_cabins_type (type)
);

CREATE TABLE IF NOT EXISTS sensors (
  id       INT PRIMARY KEY AUTO_INCREMENT,
  cabin_id INT NOT NULL,
  type     ENUM('temp_ar','umid_solo','ph','ec','luminosidade','co2','camera_visao') NOT NULL,
  unit     VARCHAR(20),
  status   ENUM('active','offline','error') NOT NULL DEFAULT 'active',
  CONSTRAINT fk_sensors_cabin FOREIGN KEY (cabin_id) REFERENCES cabins(id) ON DELETE CASCADE,
  INDEX idx_sensors_cabin (cabin_id)
);

CREATE TABLE IF NOT EXISTS readings (
  id        BIGINT        PRIMARY KEY AUTO_INCREMENT,
  sensor_id INT           NOT NULL,
  value     DECIMAL(10,2) NOT NULL,
  read_at   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_readings_sensor FOREIGN KEY (sensor_id) REFERENCES sensors(id) ON DELETE CASCADE,
  INDEX idx_readings_sensor      (sensor_id),
  INDEX idx_readings_read_at     (read_at),
  INDEX idx_readings_sensor_time (sensor_id, read_at)
);

CREATE TABLE IF NOT EXISTS alerts (
  id           INT          PRIMARY KEY AUTO_INCREMENT,
  cabin_id     INT          NOT NULL,
  sensor_id    INT          NULL,
  severity     ENUM('info','warning','critical') NOT NULL DEFAULT 'info',
  message      VARCHAR(255) NOT NULL,
  triggered_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  resolved     BOOLEAN      NOT NULL DEFAULT FALSE,
  CONSTRAINT fk_alerts_cabin  FOREIGN KEY (cabin_id)  REFERENCES cabins(id)  ON DELETE CASCADE,
  CONSTRAINT fk_alerts_sensor FOREIGN KEY (sensor_id) REFERENCES sensors(id) ON DELETE SET NULL,
  INDEX idx_alerts_cabin    (cabin_id),
  INDEX idx_alerts_severity (severity),
  INDEX idx_alerts_resolved (resolved)
);

CREATE TABLE IF NOT EXISTS crops (
  id         INT  PRIMARY KEY AUTO_INCREMENT,
  cabin_id   INT  NOT NULL,
  species    ENUM('alface','manjericao','rucula','microgreen','salsa','tomate_cereja') NOT NULL,
  planted_at DATE NOT NULL,
  status     ENUM('germinacao','crescimento','maduro','colhido','perdido') NOT NULL DEFAULT 'germinacao',
  CONSTRAINT fk_crops_cabin FOREIGN KEY (cabin_id) REFERENCES cabins(id) ON DELETE CASCADE,
  INDEX idx_crops_cabin  (cabin_id),
  INDEX idx_crops_status (status)
);
