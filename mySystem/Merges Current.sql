SELECT
    m.database,
    m.table,
--    m.partition_id,
--    m.result_part_name,
    any(toString(p.partition)) AS partition_expr_value,
    pt.partition_total_rows,
    round(m.progress * 100, 2) AS progress_percent,
    round(m.elapsed / 60, 2) AS elapsed_minutes,
    IF(m.progress = 0, NULL, round(m.elapsed / m.progress / 60, 2)) AS estimated_total_minutes,
    IF(m.progress = 0, NULL, round((m.elapsed / m.progress - m.elapsed) / 60, 2)) AS estimated_minutes_left
FROM system.merges AS m
LEFT JOIN system.parts AS p
    ON m.database = p.database
   AND m.table = p.table
   AND m.partition_id = p.partition_id
   AND p.active = 1
LEFT JOIN (
    SELECT
        database,
        table,
        partition_id,
        sum(rows) AS partition_total_rows
    FROM system.parts
    WHERE active
    GROUP BY database, table, partition_id
) AS pt
    ON m.database = pt.database
   AND m.table = pt.table
   AND m.partition_id = pt.partition_id
GROUP BY
    m.database,
    m.table,
    m.partition_id,
    m.result_part_name,
    m.progress,
    m.elapsed,
    pt.partition_total_rows
ORDER BY m.elapsed DESC
LIMIT 10;
