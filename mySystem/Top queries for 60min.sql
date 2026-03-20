SELECT
    query,
    count() AS executions,
    round(avg(query_duration_ms) / 1000, 2) as time,
    round(avg(read_rows)) as rows,
    round(avg(memory_usage)) as memory
FROM system.query_log
WHERE
    type = 2                           -- QueryFinish
    AND event_time >= now() - INTERVAL 1 MINUTES
GROUP BY query
ORDER BY executions DESC; 