SELECT
*
FROM system.text_log
ORDER BY event_time DESC
LIMIT 50;


SELECT
*
FROM system.error_log
ORDER BY event_time DESC
LIMIT 500;

SELECT *
FROM system.trace_log
ORDER BY event_time DESC
LIMIT 20;