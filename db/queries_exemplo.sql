-- ============================================================
-- Consultas de Exemplo — Global Solution FIAP 2026/1
-- ============================================================

USE cabine_db;

-- 1. Todas as leituras de uma cabine nas últimas 24h
SELECT r.id, s.type AS sensor, s.unit, r.value, r.read_at
FROM readings r
JOIN sensors s ON s.id = r.sensor_id
JOIN cabins  c ON c.id = s.cabin_id
WHERE c.id = 1 AND r.read_at >= NOW() - INTERVAL 24 HOUR
ORDER BY r.read_at DESC;

-- 2. Top 5 cabines com mais alertas críticos abertos
SELECT c.name, c.type, COUNT(a.id) AS alertas_criticos
FROM cabins c
JOIN alerts a ON a.cabin_id = c.id
WHERE a.severity = 'critical' AND a.resolved = FALSE
GROUP BY c.id, c.name, c.type
ORDER BY alertas_criticos DESC
LIMIT 5;

-- 3. Última leitura de cada sensor de uma cabine
SELECT s.id, s.type, s.unit, r.value AS ultimo_valor, r.read_at
FROM sensors s
JOIN readings r ON r.id = (
    SELECT id FROM readings WHERE sensor_id = s.id ORDER BY read_at DESC LIMIT 1
)
WHERE s.cabin_id = 1
ORDER BY s.type;

-- 4. Culturas ativas por espécie
SELECT species, COUNT(*) AS total,
    GROUP_CONCAT(CONCAT(c.name, ' (', cr.status, ')') ORDER BY c.name SEPARATOR ', ') AS cabines
FROM crops cr
JOIN cabins c ON c.id = cr.cabin_id
WHERE cr.status NOT IN ('colhido', 'perdido')
GROUP BY species;

-- 5. Dashboard resumido — saúde de todas as cabines
SELECT
    c.id, c.name, c.type, c.status,
    (SELECT COUNT(*) FROM sensors  s  WHERE s.cabin_id  = c.id AND s.status  = 'active')             AS sensores_ativos,
    (SELECT COUNT(*) FROM alerts   a  WHERE a.cabin_id  = c.id AND a.resolved = FALSE)                AS alertas_abertos,
    (SELECT COUNT(*) FROM alerts   a  WHERE a.cabin_id  = c.id AND a.severity = 'critical' AND a.resolved = FALSE) AS criticos,
    (SELECT COUNT(*) FROM crops    cr WHERE cr.cabin_id = c.id AND cr.status NOT IN ('colhido','perdido')) AS culturas_ativas,
    (SELECT MAX(r.read_at) FROM readings r JOIN sensors s ON s.id = r.sensor_id WHERE s.cabin_id = c.id) AS ultima_leitura
FROM cabins c ORDER BY c.type, c.name;

-- 6. Alertas não resolvidos por severidade
SELECT a.id, c.name AS cabine, s.type AS sensor, a.severity, a.message,
    TIMESTAMPDIFF(MINUTE, a.triggered_at, NOW()) AS minutos_aberto
FROM alerts a
JOIN cabins c ON c.id = a.cabin_id
LEFT JOIN sensors s ON s.id = a.sensor_id
WHERE a.resolved = FALSE
ORDER BY FIELD(a.severity, 'critical', 'warning', 'info'), a.triggered_at;

-- 7. Variação de temperatura nas últimas 6h (cabine 1)
SELECT DATE_FORMAT(r.read_at, '%H:%i') AS horario, r.value AS temp_c,
    CASE WHEN r.value < 18 THEN 'BAIXA' WHEN r.value > 30 THEN 'ALTA' ELSE 'NORMAL' END AS status
FROM readings r
JOIN sensors s ON s.id = r.sensor_id
WHERE s.cabin_id = 1 AND s.type = 'temp_ar' AND r.read_at >= NOW() - INTERVAL 6 HOUR
ORDER BY r.read_at;
