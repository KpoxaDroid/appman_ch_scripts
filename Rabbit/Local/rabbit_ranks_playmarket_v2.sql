--drop all tables anc mvs
DROP VIEW IF EXISTS mv_queue_raw_playmarket_store_results;
SELECT sleep(3);
DROP TABLE IF EXISTS rabbit_consumer_playmarket_store_results;

CREATE TABLE rabbit_consumer_playmarket_store_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'PlaymarketStoreResults',     -- имя существующей очереди     
	rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1;              

-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_playmarket_store_results;
CREATE TABLE queue_raw_playmarket_store_results 
(
	message        String,
    channel_id     String,
    delivery_tag   UInt64,
    redelivered    UInt8,
    received_at    DateTime   DEFAULT now()
) 
ENGINE = MergeTree
ORDER BY (received_at)
TTL received_at + INTERVAL 1 HOUR;


-- table to store RAW queue mesages
DROP TABLE IF EXISTS buffer_queue_raw_playmarket_store_results;
CREATE TABLE buffer_queue_raw_playmarket_store_results 
AS queue_raw_playmarket_store_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_playmarket_store_results', 8, 10, 300, 50000, 10000000, 1000, 100000000000);


-- mv to store RAW queue mesages
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_store_results 
TO buffer_queue_raw_playmarket_store_results
AS
SELECT
    message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_store_results;

-- MAIN mvs

-- apps table fill
CREATE TABLE IF NOT EXISTS buffer_apps_playmarket AS apps ENGINE = Buffer(currentDatabase(), apps, 16, 30, 300, 100000, 100000000, 2500, 25000000000);

DROP VIEW IF EXISTS mv_consumer_playmarket_store_results_to_apps;
CREATE MATERIALIZED VIEW mv_consumer_playmarket_store_results_to_apps 
TO buffer_apps_playmarket       
AS
SELECT
    1                                        		  AS appstore_id,
    JSONExtractString(message, 'country')             AS country_id,
    arrayJoin(JSONExtract(message,'apps','Array(String)')) AS package,
    1 													AS is_alive,
    toDateTime(0)                                    AS refreshed_at
FROM queue_raw_playmarket_store_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target') AND JSONHas(message,'apps');                      


-- ranks table fill
CREATE TABLE IF NOT EXISTS buffer_ranks_playmarket AS ranks ENGINE = Buffer(currentDatabase(), ranks, 16, 30, 300, 1000000, 500000000, 8500, 85000000000);

DROP VIEW IF EXISTS mv_consumer_playmarket_store_results_to_ranks;
CREATE MATERIALIZED VIEW mv_consumer_playmarket_store_results_to_ranks 
TO buffer_ranks_playmarket
AS
SELECT
    1 AS appstore_id,
    JSONExtractString(message, 'country') AS country_id,
    lower(trim(JSONExtractString(message, 'target'))) AS keyword,
    tupleElement(zipped, 2) AS package,
    toUInt8(tupleElement(zipped, 1)) AS rank,
    today() AS refreshed_at
FROM
(
    SELECT message,
        arrayZip(
            arrayEnumerate(JSONExtract(message, 'apps', 'Array(String)')),
            JSONExtract(message, 'apps', 'Array(String)')
        ) AS zipped
    FROM queue_raw_playmarket_store_results
) 
ARRAY JOIN zipped
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target') AND JSONHas(message,'apps');

-- keywords_ranks table fill
CREATE TABLE IF NOT EXISTS buffer_keywords_ranks_playmarket AS keywords_ranks ENGINE = Buffer(currentDatabase(), keywords_ranks, 16, 30, 300, 10000, 1000000, 20000, 20000000);

DROP VIEW IF EXISTS mv_consumer_playmarket_store_results_to_keywords_ranks;
CREATE MATERIALIZED VIEW mv_consumer_playmarket_store_results_to_keywords_ranks
TO buffer_keywords_ranks_playmarket
AS
SELECT
    1 AS appstore_id,
    JSONExtractString(message, 'country') AS country_id,
    lower(trim(JSONExtractString(message, 'target'))) AS keyword,
    least(10, greatest(0, JSONExtract(JSONExtractString(message, 'custom'), 'pr', 'UInt8'))) AS pr,
    NULLIf(
      parseDateTimeBestEffortOrNull(JSONExtractString(JSONExtractString(message, 'custom'), 'pr_refreshed_at')),
      toDateTime(0)
    ) AS pr_refreshed_at,       
    now() AS refreshed_at
FROM queue_raw_playmarket_store_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target');

--***************** SELECTS ***************** 
WITH
    (SELECT count() FROM buffer_queue_raw_playmarket_store_results) AS buf,
    (SELECT count() FROM queue_raw_playmarket_store_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT COUNT() FROM queue_raw_playmarket_store_results;