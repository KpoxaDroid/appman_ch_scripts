WITH
    JSONLength(message, 'apps') > 0 AS has_apps,
    least(10,greatest(0,toUInt8(ifNull(JSONExtract(JSONExtractString(message, 'custom'), 'pr', 'UInt8'), 0)))) AS raw_pr,
    ifNull(parseDateTimeBestEffortOrNull(JSONExtractString(JSONExtractString(message, 'custom'), 'pr_refreshed_at')),toDateTime(0)) AS raw_pr_refreshed_at
SELECT
	appstore_id,
	JSONExtractString(message, 'country') AS country_id,
	lower(trim(JSONExtractString(message, 'target'))) AS keyword,
	IF(has_apps, raw_pr, IF(raw_pr IN (0, 1, 2), 1, raw_pr)) AS pr,
	IF(has_apps, raw_pr_refreshed_at, IF(raw_pr = 0, now(), raw_pr_refreshed_at)) AS pr_refreshed_at,
	now() AS refreshed_at
FROM
	queue_raw_store_results
WHERE
	JSONHas(message, 'country')	AND JSONHas(message, 'target');


SELECT appstore_id, count() FROM remote_buffer_keywords_ranks WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;

SELECT count() FROM remote_buffer_keywords_ranks  WHERE created_at > NOW() - INTERVAL 1 HOUR;

SELECT * FROM ranks_local 
ORDER by created_at  DESC
LIMIT 10

SELECT * FROM ranks_local
WHERE 
 	appstore_id  = 1
 	AND country_id  = 'BA'
 	AND keyword = 'vulture'
 	
SELECT count(*) FROM dist_ranks 
WHERE created_at > NOW() - INTERVAL 1 HOUR;
