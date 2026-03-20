--drop all tables anc mvs
DROP VIEW IF EXISTS mv_queue_raw_playmarket_store_results;
DROP VIEW IF EXISTS mv_queue_raw_appstore_store_results;
SELECT sleep(3);


---- CREATE MAIN RABBIT TABLES  ----
DROP TABLE IF EXISTS rabbit_consumer_playmarket_store_results;
CREATE TABLE rabbit_consumer_playmarket_store_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'PlaymarketStoreResults',     -- имя существующей очереди     
	rabbitmq_max_block_size = 100000,	 -- 50k messages read		
	rabbitmq_flush_interval_ms = 5000,  -- 10seconds	
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;

DROP TABLE IF EXISTS rabbit_consumer_appstore_store_results;  
CREATE TABLE rabbit_consumer_appstore_store_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
	rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'AppstoreStoreResults',     -- имя существующей очереди     
	rabbitmq_max_block_size = 100000,	 -- 50k messages read		
	rabbitmq_flush_interval_ms = 30000,  -- 10seconds	
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;    


-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_store_results;
CREATE TABLE queue_raw_store_results 
(
	appstore_id 	UInt8,	
	message        String,
    channel_id     String,
    delivery_tag   UInt64,
    redelivered    UInt8,
    received_at    DateTime   DEFAULT now(),  
    INDEX idx_appstore_id   appstore_id  TYPE set(0) GRANULARITY 64
) 
ENGINE = MergeTree
ORDER BY (received_at)
TTL received_at + INTERVAL 30 MINUTE;

-- create BUFFER to store RAW queue mesages
DROP TABLE IF EXISTS buffer_queue_raw_store_results;
CREATE TABLE buffer_queue_raw_store_results 
AS queue_raw_store_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_store_results', 8, 10, 100, 50000, 10000000, 1000, 100000000000);

-- mv to store RAW queue mesages
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_store_results 
TO buffer_queue_raw_store_results
AS
SELECT
	1 				AS appstore_id,     
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_store_results;

CREATE MATERIALIZED VIEW mv_queue_raw_appstore_store_results 
TO buffer_queue_raw_store_results
AS
SELECT
	2				AS appstore_id,     
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_appstore_store_results;

--------------------------- MAIN mvs ---------------------------

-- TO_APPS_RANKED
DROP VIEW IF EXISTS mv_consumer_store_results_to_apps_ranked;
CREATE MATERIALIZED VIEW mv_consumer_store_results_to_apps_ranked 
TO remote_buffer_apps_ranked
AS
SELECT
    appstore_id,
    JSONExtractString(message, 'country')             AS country_id,
    arrayJoin(JSONExtract(message,'apps','Array(String)')) AS package
FROM queue_raw_store_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target') AND JSONLength(message, 'apps') > 0;   

-- TO_KEYWORDS_RANKS
DROP VIEW IF EXISTS mv_consumer_store_results_to_keywords_ranks;
CREATE MATERIALIZED VIEW mv_consumer_store_results_to_keywords_ranks 
TO remote_buffer_keywords_ranks
AS 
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

-- CREATE RANKS LOCAL
DROP TABLE IF EXISTS ranks_local;
CREATE TABLE IF NOT EXISTS ranks_local 
(
	appstore_id LowCardinality(UInt8),
	country_id LowCardinality(FixedString(2)),
	keyword String,
	package String,
	rank LowCardinality(UInt8),
	refreshed_at Date,
	created_at DateTime DEFAULT now()	
)
ENGINE = MergeTree
TTL created_at + toIntervalMinute(30)
ORDER BY (appstore_id, country_id, package, keyword, refreshed_at);

-- BUFFER for ranks_local
DROP TABLE IF EXISTS buffer_ranks_local;
CREATE TABLE buffer_ranks_local AS ranks_local ENGINE = Buffer(currentDatabase(), ranks_local, 8, 20, 80, 1000000, 500000000, 85000, 85000000000);

-- TO_RANKS_LOCAL
DROP VIEW IF EXISTS mv_consumer_store_results_to_ranks_local;
CREATE MATERIALIZED VIEW mv_consumer_store_results_to_ranks_local 
TO buffer_ranks_local
AS
SELECT
    appstore_id,
    JSONExtractString(message, 'country') AS country_id,
    lower(trim(JSONExtractString(message, 'target'))) AS keyword,
    tupleElement(zipped, 2) AS package,
    toUInt8(tupleElement(zipped, 1)) AS rank,
    today() AS refreshed_at
FROM
(
    SELECT 
    	appstore_id, 
    	message,
        arrayZip(
            arrayEnumerate(JSONExtract(message, 'apps', 'Array(String)')),
            JSONExtract(message, 'apps', 'Array(String)')
        ) AS zipped
    FROM queue_raw_store_results
) 
ARRAY JOIN zipped
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target') AND JSONLength(message, 'apps') > 0;


-- TO DIST_RANKS
DROP VIEW IF EXISTS mv_ranks_local_to_dist_ranks;
CREATE MATERIALIZED VIEW mv_ranks_local_to_dist_ranks 
TO buffer_ranks
AS SELECT
	appstore_id,
	country_id,
	keyword,
	package,
	rank,
	refreshed_at,
	created_at
FROM ranks_local;

-- TO REMOTE_RANKS_LATEST_BY_KEYWORD;
DROP VIEW IF EXISTS mv_ranks_local_to_remote_ranks_latest_by_keyword;
CREATE MATERIALIZED VIEW mv_ranks_local_to_remote_ranks_latest_by_keyword 
TO remote_buffer_ranks_latest_by_keyword
AS SELECT  
    appstore_id,
    country_id,
    keyword,
    package,
    rank,
    refreshed_at    
FROM ranks_local;

-- TO REMOTE_RANKS_LATEST_BY_PACKAGE;
DROP VIEW IF EXISTS mv_ranks_local_to_remote_ranks_latest_by_package;
CREATE MATERIALIZED VIEW mv_ranks_local_to_remote_ranks_latest_by_package 
TO remote_buffer_ranks_latest_by_package
AS SELECT
	appstore_id,
	country_id,
	keyword,
	package,
	rank,
	refreshed_at
FROM ranks_local;


--***************** SELECTS ***************** 
WITH
    (SELECT count() FROM buffer_queue_raw_store_results) AS buf,
    (SELECT count() FROM queue_raw_store_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT COUNT() FROM queue_raw_store_results;
SELECT COUNT() FROM ranks_local;

SELECT appstore_id, count() FROM remote_buffer_keywords_ranks WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;
SELECT appstore_id, count() FROM remote_buffer_apps_ranked WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;
SELECT appstore_id, count() FROM remote_buffer_ranks_latest_by_package WHERE refreshed_at = toDate(NOW()) GROUP by appstore_id;
SELECT appstore_id, count() FROM remote_buffer_ranks_latest_by_keyword WHERE refreshed_at = toDate(NOW()) GROUP by appstore_id;
SELECT appstore_id, count() FROM remote_buffer_ranks_latest WHERE refreshed_at = toDate(NOW()) GROUP by appstore_id;

SELECT appstore_id, count() FROM dist_ranks WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;
