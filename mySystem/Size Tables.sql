SELECT
	c.database,
	c.table,
	formatReadableSize(SUM(c.data_uncompressed_bytes)) AS uncompressed_size,
	formatReadableSize(SUM(c.data_compressed_bytes)) AS compressed_size,
	-- Коэффициент сжатия как отношение (compressed / uncompressed)
    IF(
        SUM(c.data_uncompressed_bytes) > 0,
	ROUND(
            SUM(c.data_compressed_bytes) / SUM(c.data_uncompressed_bytes),
	2
        ),
	0
    ) AS compression_ratio
FROM
	system.columns c
where
	1 = 1
	and c.database = 'ClickhouseAppman'
GROUP BY
	c.database,
	c.table
ORDER BY
	SUM(c.data_compressed_bytes) desc