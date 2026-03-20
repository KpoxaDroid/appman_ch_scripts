SELECT count(partition) AS total_partitions
FROM system.parts
WHERE
      active
  AND database = 'ClickhouseAppman'
  AND table    = 'apps' 