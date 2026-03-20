WITH
    JSONLength(message, 'apps') > 0 AS has_apps,
    least(10, greatest(0, JSONExtract(JSONExtractString(message, 'custom'), 'pr', 'UInt8'))) AS raw_pr,
    IFNULL(
        parseDateTimeBestEffortOrNull(
            JSONExtractString(JSONExtractString(message, 'custom'), 'pr_refreshed_at')
        ),
        toDateTime(0)
    ) AS raw_pr_refreshed_at
SELECT
	appstore_id,
	JSONExtractString(message, 'country') AS country_id,
	lower(trim(JSONExtractString(message, 'target'))) AS keyword,
	IF(
        has_apps,
        raw_pr,
        IF(raw_pr in (0,1,2), 1, raw_pr)
    ) AS pr,
	IF(
        has_apps,
        raw_pr_refreshed_at,
        IF(raw_pr = 0, now(), raw_pr_refreshed_at)
    ) AS pr_refreshed_at,
	now() AS refreshed_at
FROM
	queue_raw_store_results
WHERE
	JSONHas(message, 'country')
	AND JSONHas(message, 'target');




SELECT
    appstore_id,
    JSONExtractString(message, 'country')                                AS country_id,
    lower(trim(JSONExtractString(message, 'target')))                    AS keyword,
    IF(
      	JSONLength(message, 'apps') > 0,
      	least(10, greatest(0, JSONExtract(JSONExtractString(message, 'custom'), 'pr', 'UInt8'))),
      	1  -- set pr to bad_keyword
    )                                                                     AS pr,
    IF(
      	JSONLength(message, 'apps') > 0,
      	IFNULL(parseDateTimeBestEffortOrNull(JSONExtractString(JSONExtractString(message, 'custom'), 'pr_refreshed_at')), toDateTime(0)),
     	now()
    )                                                                     AS pr_refreshed_at,
    now()                                                                 AS refreshed_at
FROM queue_raw_store_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target');