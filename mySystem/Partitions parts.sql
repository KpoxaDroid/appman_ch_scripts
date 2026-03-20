SELECT
    database,
    table,
    partition,
    count()                               AS parts_count,
    sum(rows)                             AS partition_total_rows,
    min(rows)                             AS min_part_rows,
    max(rows)                             AS max_part_rows,
    trunc(avg(rows))                      AS avg_part_rows,
    trunc(sum(bytes_on_disk)/1024/1024)   AS Size_MB,
    trunc(min(bytes_on_disk)/1024/1024)   AS Size_Min_MB,
    trunc(max(bytes_on_disk)/1024/1024)   AS Size_Max_MB,
    trunc(avg(bytes_on_disk)/1024/1024)   AS Size_Avg_MB,
    min(modification_time)                AS oldest,
    max(modification_time)                AS newest,
    concat(
      'OPTIMIZE TABLE ',
      database, '.', table,
      ' PARTITION ',
      partition,
      ' FINAL;'
    )                                     AS optimize_query
FROM system.parts
WHERE
      active
  AND database = 'appman'
  AND table    = 'apps_similar'
GROUP BY
    database,
    table,
    partition
ORDER BY
    parts_count DESC
LIMIT 500;
