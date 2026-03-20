DROP VIEW IF EXISTS mv_queue_raw_playmarket_suggest_results;
SELECT sleep(3);
--DETACH TABLE IF EXISTS rabbit_consumer_playmarket_suggest_results;
DROP TABLE IF EXISTS rabbit_consumer_playmarket_suggest_results;
SELECT sleep(1);

--************ playmarket_suggest_results *****************    
CREATE TABLE rabbit_consumer_playmarket_suggest_results
(
    message String          -- тело сообщения целиком
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit:5672',
    rabbitmq_format        = 'JSONAsString', 
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
    rabbitmq_queue_base    = 'PlaymarketSuggestResults',        
    rabbitmq_num_consumers = 1;              
    

-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_playmarket_suggest_results;
CREATE TABLE queue_raw_playmarket_suggest_results 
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
DROP TABLE IF EXISTS buffer_queue_raw_playmarket_suggest_results;
CREATE TABLE buffer_queue_raw_playmarket_suggest_results
AS queue_raw_playmarket_suggest_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_playmarket_suggest_results', 8, 10, 300, 50000, 10000000, 1000, 100000000000);


-- mv to store RAW queue mesages
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_suggest_results
TO buffer_queue_raw_playmarket_suggest_results
AS
SELECT
    message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_suggest_results;

-- MAIN MV ---
SELECT sleep(1);

-- buffer
DROP TABLE IF EXISTS buffer_keywords_suggests;
CREATE TABLE buffer_keywords_suggests AS keywords_suggests ENGINE = Buffer(currentDatabase(), keywords_suggests, 16, 30, 300, 10000, 1000000, 20000, 20000000);

-- mv to buffer
DROP VIEW IF EXISTS mv_consumer_playmarket_suggest_results;
CREATE MATERIALIZED VIEW mv_consumer_playmarket_suggest_results
TO buffer_keywords_suggests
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
    FROM queue_raw_playmarket_suggest_results
    WHERE JSONHas(message, 'target') AND JSONHas(message,'country') AND JSONHas(message,'suggests')
)
ARRAY JOIN
	arrayConcat(
	    -- add to appstore_id = 1 Playmarket
		arrayMap(x -> tuple(1, tupleElement(x,1), tupleElement(x,2)), keyword_ts_pairs),
		-- add to appstore_id = 2 iOS
	    arrayMap(x -> tuple(2, tupleElement(x,1), tupleElement(x,2)), keyword_ts_pairs)
	) AS results;


--***************** SELECTS ***************** 
WITH
    (SELECT count() FROM buffer_queue_raw_playmarket_suggest_results) AS buf,
    (SELECT count() FROM queue_raw_playmarket_suggest_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT COUNT() FROM queue_raw_playmarket_suggest_results;
SELECT COUNT() FROM keywords_suggests WHERE appstore_id = 1;
