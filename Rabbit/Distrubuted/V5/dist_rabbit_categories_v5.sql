DROP VIEW IF EXISTS mv_queue_raw_playmarket_category_results;
DROP VIEW IF EXISTS mv_queue_raw_appstore_category_results;
SELECT sleep(3);

-- CREATE MAIN TABLES ----
DROP TABLE IF EXISTS rabbit_consumer_playmarket_category_results;
CREATE TABLE rabbit_consumer_playmarket_category_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'PlaymarketCategoryResults',     -- имя существующей очереди     
    rabbitmq_max_block_size = 50000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;    


DROP TABLE IF EXISTS rabbit_consumer_appstore_category_results;
CREATE TABLE rabbit_consumer_appstore_category_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'AppstoreCategoryResults',     -- имя существующей очереди     
    rabbitmq_max_block_size = 50000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;


-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_category_results;
CREATE TABLE queue_raw_category_results 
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

-- table to store RAW queue mesages
DROP TABLE IF EXISTS buffer_queue_raw_category_results;
CREATE TABLE buffer_queue_raw_category_results
AS queue_raw_category_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_category_results', 8, 10, 60, 10000, 10000000, 1000, 100000000000);

-- MV TO CONSUMERS ---
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_category_results
TO buffer_queue_raw_category_results
AS
SELECT
	1 				AS appstore_id,       
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_category_results;

CREATE MATERIALIZED VIEW mv_queue_raw_appstore_category_results
TO buffer_queue_raw_category_results
AS
SELECT
	2 				AS appstore_id,
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_appstore_category_results;

-- MAIN MV ---   
SELECT sleep(1);

-- mv to category_ranks
DROP VIEW IF EXISTS mv_consumer_category_results_to_category_ranks;
CREATE MATERIALIZED VIEW mv_consumer_category_results_to_category_ranks
TO remote_buffer_category_ranks
AS
SELECT
    appstore_id,
    JSONExtractString(message, 'country')                    AS country_id,
    JSONExtractString(message, 'category')                   AS category,
    JSONExtractString(message, 'sub_category')               AS sub_category,                                                           
    now()                                                    AS refreshed_at
FROM queue_raw_category_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'category') AND JSONHas(message, 'sub_category');


-- mv to category_ranks_latest
DROP VIEW IF EXISTS mv_consumer_category_results_to_category_ranks_latest;
CREATE MATERIALIZED VIEW mv_consumer_category_results_to_category_ranks_latest
TO remote_buffer_category_ranks_latest
AS
SELECT
    appstore_id,
    JSONExtractString(message, 'country')                 	AS country_id,
    JSONExtractString(message, 'category')					AS category,
    JSONExtractString(message, 'sub_category')				AS sub_category,
    tupleElement(zipped, 2) AS package,
    toUInt8(tupleElement(zipped, 1)) AS rank,
    now() AS refreshed_at
FROM
(
    SELECT 
    	appstore_id, 
    	message,
        arrayZip(
            arrayEnumerate(JSONExtract(message, 'apps', 'Array(String)')),
            JSONExtract(message, 'apps', 'Array(String)')
        ) AS zipped    
    FROM queue_raw_category_results
    WHERE JSONLength(message, 'apps') > 0
)
ARRAY JOIN zipped
WHERE JSONHas(message, 'country') AND JSONHas(message, 'category') AND JSONHas(message, 'sub_category') AND LENGTH(package) > 0
SETTINGS
	parts_to_delay_insert = 10000,
	parts_to_throw_insert = 20000,
	max_partitions_per_insert_block = 0,
	max_insert_block_size = 1048576, -- Ensure large blocks are processed (1MB by default)
    max_threads = 8; -- Use a reasonable number of threads for the processing step (adjust based on CPU cores)	

    
-- mv to category_ranks_daily
DROP VIEW IF EXISTS mv_consumer_category_results_to_category_ranks_history;
CREATE MATERIALIZED VIEW mv_consumer_category_results_to_category_ranks_history
TO remote_buffer_category_ranks_history
AS
SELECT
    appstore_id,
    JSONExtractString(message, 'country')                 	AS country_id,
    JSONExtractString(message, 'category')					AS category,
    JSONExtractString(message, 'sub_category')				AS sub_category,
    tupleElement(zipped, 2) AS package,
    toUInt8(tupleElement(zipped, 1)) AS rank,
    today() AS refreshed_at,
    now() as created_at
FROM
(
    SELECT 
    	appstore_id, 
    	message,
        arrayZip(
            arrayEnumerate(JSONExtract(message, 'apps', 'Array(String)')),
            JSONExtract(message, 'apps', 'Array(String)')
        ) AS zipped    
    FROM queue_raw_category_results
    WHERE JSONLength(message, 'apps') > 0
)
ARRAY JOIN zipped
WHERE JSONHas(message, 'country') AND JSONHas(message, 'category') AND JSONHas(message, 'sub_category') AND LENGTH(package) > 0
SETTINGS
	parts_to_delay_insert = 10000,
	parts_to_throw_insert = 20000,
	max_partitions_per_insert_block = 0,
	max_insert_block_size = 1048576, -- Ensure large blocks are processed (1MB by default)
    max_threads = 8; -- Use a reasonable number of threads for the processing step (adjust based on CPU cores)	

    
    
-- SELECTS
WITH
    (SELECT count() FROM buffer_queue_raw_category_results) AS buf,
    (SELECT count() FROM queue_raw_category_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT appstore_id, COUNT() FROM buffer_queue_raw_category_results GROUP by appstore_id;
SELECT appstore_id, COUNT() FROM queue_raw_category_results GROUP by appstore_id;

-- select remote check
SELECT appstore_id, count() FROM remote_buffer_category_ranks_latest WHERE refreshed_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;