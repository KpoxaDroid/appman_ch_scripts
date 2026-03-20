SELECT
	c.database,
	c.table,
	c.name AS column_name,
	c.type,
	c.compression_codec,
	formatReadableSize(SUM(c.data_uncompressed_bytes)) AS uncompressed_size,
	formatReadableSize(SUM(c.data_compressed_bytes)) AS compressed_size,
    IF(
        SUM(c.data_uncompressed_bytes) > 0,
	ROUND(SUM(c.data_compressed_bytes) / SUM(c.data_uncompressed_bytes),
	2),
	0
    ) AS compression_ratio
FROM
	system.columns c
WHERE
	c.database = 'ClickhouseAppman'
	AND c.table = 'ranks'
GROUP BY
	c.database,
	c.table,
	c.name,
	c.type,   
    c.compression_codec
ORDER BY
    c.database,
    c.table,
    c.name;
