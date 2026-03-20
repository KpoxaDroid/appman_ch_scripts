DROP VIEW IF EXISTS mv_queue_raw_appstore_suggest_results;
DROP VIEW IF EXISTS mv_queue_raw_playmarket_suggest_results;
SELECT sleep(3);

---- CREATE MAIN RABBIT TABLES  ----
DROP TABLE IF EXISTS rabbit_consumer_playmarket_suggest_results;
CREATE TABLE rabbit_consumer_playmarket_suggest_results
(
    message String          -- тело сообщения целиком
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString', 
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
    rabbitmq_queue_base    = 'PlaymarketSuggestResults',        
    rabbitmq_num_consumers = 1;  

DROP TABLE IF EXISTS rabbit_consumer_appstore_suggest_results;
CREATE TABLE rabbit_consumer_appstore_suggest_results
(
    message String          -- тело сообщения целиком
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString', 
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
    rabbitmq_queue_base    = 'AppstoreSuggestResults',        
    rabbitmq_num_consumers = 1;              
    

-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_suggest_results;
CREATE TABLE queue_raw_suggest_results 
(
	appstore_id    UInt8,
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
DROP TABLE IF EXISTS buffer_queue_raw_suggest_results;
CREATE TABLE buffer_queue_raw_suggest_results
AS queue_raw_suggest_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_suggest_results', 8, 10, 300, 50000, 10000000, 1000, 100000000000);

CREATE MATERIALIZED VIEW mv_queue_raw_appstore_suggest_results
TO queue_raw_suggest_results
AS
SELECT
	2 				AS appstore_id,     
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_appstore_suggest_results;

CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_suggest_results
TO queue_raw_suggest_results
AS
SELECT
	1 				AS appstore_id,     
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_suggest_results;


-- MAIN MV ---
SELECT sleep(3);


-- mv to remote_buffer
-- вставляем в обе таблицы сразу одно и тоже из обоиз очередей
DROP VIEW IF EXISTS mv_consumer_suggest_results_to_keywords_suggests;
CREATE MATERIALIZED VIEW mv_consumer_suggest_results_to_keywords_suggests
TO remote_buffer_keywords_suggests
AS
SELECT
    results.1                                      	AS appstore_id,
    JSONExtractString(message, 'country')      		AS country_id,
    results.2                                    	AS keyword,
    results.3                                    	AS refreshed_at,
    now()                                      		AS created_at
FROM (
    SELECT
        message,
        arrayConcat(
            [tuple(lower(trim(JSONExtractString(message, 'target'))), now())],
            arrayMap(s->tuple(lower(trim(s)), toDateTime(0)), JSONExtract(message, 'suggests', 'Array(String)'))
        ) AS keyword_ts_pairs
    FROM queue_raw_suggest_results
    WHERE JSONHas(message, 'target') AND JSONHas(message,'country') AND JSONHas(message,'suggests')
)
ARRAY JOIN
	arrayConcat(
	    -- add to appstore_id = 1 Playmarket
		arrayMap(x -> tuple(1, tupleElement(x,1), tupleElement(x,2)), keyword_ts_pairs),
		-- add to appstore_id = 2 iOS
	    arrayMap(x -> tuple(2, tupleElement(x,1), tupleElement(x,2)), keyword_ts_pairs)
	) AS results;


-- SELECTS
WITH
    (SELECT count() FROM buffer_queue_raw_suggest_results) AS buf,
    (SELECT count() FROM queue_raw_suggest_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT appstore_id, COUNT() FROM buffer_queue_raw_suggest_results GROUP by appstore_id;
SELECT appstore_id, COUNT() FROM queue_raw_suggest_results GROUP by appstore_id;

-- select remote check
SELECT appstore_id, count() FROM remote_buffer_keywords_suggests WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;