-- ============================================================
-- Seeds — dados iniciais para demonstração
-- Global Solution FIAP 2026/1
-- ============================================================

USE cabine_db;

-- Senha de ambos: Cabine@2026 (hash BCrypt workFactor=12)
INSERT INTO users (name, email, password_hash, role) VALUES
('Administrador',  'admin@cabine.io',    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/lewqVZTVHt3y6Zcv6', 'admin'),
('Operador Terra', 'operador@cabine.io', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/lewqVZTVHt3y6Zcv6', 'operator');

INSERT INTO cabins (user_id, name, location, type, status) VALUES
(1, 'Heliópolis-01',      'Av. Almirante Delamare, 1088 — Heliópolis, São Paulo SP', 'terrestre', 'active'),
(1, 'Lunar-Base-Artemis', '0.6413°N 23.4733°E — Mare Tranquillitatis, Lua',          'espacial',  'active');

-- Sensores cabine 1 (terrestre)
INSERT INTO sensors (cabin_id, type, unit, status) VALUES
(1, 'temp_ar',      '°C',  'active'),
(1, 'umid_solo',    '%',   'active'),
(1, 'ph',           'pH',  'active'),
(1, 'luminosidade', 'lux', 'active'),
(1, 'co2',          'ppm', 'active'),
(1, 'camera_visao', '',    'active');

-- Sensores cabine 2 (espacial)
INSERT INTO sensors (cabin_id, type, unit, status) VALUES
(2, 'temp_ar',      '°C',  'active'),
(2, 'umid_solo',    '%',   'active'),
(2, 'ph',           'pH',  'active'),
(2, 'luminosidade', 'lux', 'active'),
(2, 'co2',          'ppm', 'active'),
(2, 'camera_visao', '',    'active');

INSERT INTO crops (cabin_id, species, planted_at, status) VALUES
(1, 'alface',    '2026-05-10', 'crescimento'),
(1, 'manjericao','2026-05-20', 'germinacao'),
(2, 'rucula',    '2026-05-15', 'crescimento'),
(2, 'microgreen','2026-06-01', 'germinacao');

-- Leituras sensor 1 (temp_ar, cabine 1)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(1, 21.8, NOW() - INTERVAL 24 HOUR), (1, 22.1, NOW() - INTERVAL 22 HOUR),
(1, 23.4, NOW() - INTERVAL 20 HOUR), (1, 24.7, NOW() - INTERVAL 18 HOUR),
(1, 25.9, NOW() - INTERVAL 16 HOUR), (1, 26.3, NOW() - INTERVAL 14 HOUR),
(1, 25.1, NOW() - INTERVAL 12 HOUR), (1, 24.0, NOW() - INTERVAL 10 HOUR),
(1, 23.2, NOW() - INTERVAL  8 HOUR), (1, 22.5, NOW() - INTERVAL  6 HOUR),
(1, 21.9, NOW() - INTERVAL  4 HOUR), (1, 22.3, NOW() - INTERVAL  2 HOUR),
(1, 23.6, NOW() - INTERVAL  1 HOUR), (1, 24.2, NOW());

-- Leituras sensor 2 (umid_solo, cabine 1)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(2, 78.0, NOW() - INTERVAL 24 HOUR), (2, 73.0, NOW() - INTERVAL 20 HOUR),
(2, 65.0, NOW() - INTERVAL 16 HOUR), (2, 52.0, NOW() - INTERVAL 12 HOUR),
(2, 38.0, NOW() - INTERVAL  8 HOUR), (2, 79.0, NOW() - INTERVAL  7 HOUR),
(2, 73.0, NOW() - INTERVAL  4 HOUR), (2, 61.0, NOW() - INTERVAL  1 HOUR),
(2, 57.5, NOW());

-- Leituras sensor 3 (ph, cabine 1)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(3, 6.10, NOW() - INTERVAL 20 HOUR), (3, 6.25, NOW() - INTERVAL 12 HOUR),
(3, 6.15, NOW() - INTERVAL  6 HOUR), (3, 6.20, NOW());

-- Leituras sensor 4 (luminosidade, cabine 1)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(4,    45.0, NOW() - INTERVAL 22 HOUR), (4, 14200.0, NOW() - INTERVAL 16 HOUR),
(4, 15800.0, NOW() - INTERVAL 10 HOUR), (4, 14700.0, NOW() - INTERVAL  2 HOUR);

-- Leituras sensor 5 (co2, cabine 1)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(5, 1450.0, NOW() - INTERVAL 22 HOUR), (5, 1200.0, NOW() - INTERVAL 16 HOUR),
(5,  890.0, NOW() - INTERVAL 10 HOUR), (5,  620.0, NOW() - INTERVAL  2 HOUR);

-- Leituras cabine 2 (espacial)
INSERT INTO readings (sensor_id, value, read_at) VALUES
(7, 22.5, NOW() - INTERVAL 12 HOUR), (7, 22.8, NOW()),
(8, 80.0, NOW() - INTERVAL 12 HOUR), (8, 64.5, NOW()),
(9,  6.2, NOW() - INTERVAL 12 HOUR), (9,  6.1, NOW()),
(10, 14500.0, NOW() - INTERVAL 6 HOUR),
(11,  900.0,  NOW() - INTERVAL 6 HOUR), (11, 780.0, NOW());

INSERT INTO alerts (cabin_id, sensor_id, severity, message, resolved) VALUES
(1, 2, 'warning',  'Umidade do solo BAIXA: 38.0% (mínimo: 40%). Verificar irrigação.',             TRUE),
(1, 1, 'info',     'Temperatura estabilizou em 24.2°C após pico de 26.3°C.',                       TRUE),
(1, 6, 'critical', 'PRAGA DETECTADA: pulgão (aphid) — confiança 87%. Acionar protocolo imediato!', FALSE),
(2, 7, 'warning',  'Temperatura fora do range esperado para ambiente lunar: 22.8°C.',               FALSE),
(1, 5, 'info',     'CO2 no limite inferior (620 ppm). Fotossíntese pode estar reduzida.',           FALSE);
