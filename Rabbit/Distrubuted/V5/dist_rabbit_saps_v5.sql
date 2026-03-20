DROP VIEW IF EXISTS mv_queue_raw_appstore_sap_results;
SELECT sleep(3);

DROP TABLE IF EXISTS rabbit_consumer_appstore_sap_results;
CREATE TABLE rabbit_consumer_appstore_sap_results
(
    message String          
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          
    rabbitmq_commit_on_select = 1,		 -- auto ask -= true
	rabbitmq_queue_base    = 'AppstoreSapResults',
    rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
    rabbitmq_num_consumers = 1;

-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_sap_results;
CREATE TABLE queue_raw_sap_results 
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
DROP TABLE IF EXISTS buffer_queue_raw_sap_results;
CREATE TABLE IF NOT EXISTS  buffer_queue_raw_sap_results 
AS queue_raw_sap_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_sap_results', 8, 10, 300, 50000, 10000000, 1000, 100000000000);


-- mv to store RAW queue mesages
DROP VIEW IF EXISTS mv_queue_raw_appstore_sap_results;
CREATE MATERIALIZED VIEW mv_queue_raw_appstore_sap_results
TO buffer_queue_raw_sap_results
AS
SELECT
    message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_appstore_sap_results;

--------------------------

SELECT sleep(3);

-- write to keywords_saps table
DROP VIEW IF EXISTS mv_consumer_sap_results_to_keywords_saps;
CREATE MATERIALIZED VIEW mv_consumer_sap_results_to_keywords_saps
TO remote_buffer_keywords_saps
AS
SELECT
    JSONExtractString(message, 'country') AS country_id,
    lower(trim(JSONExtractString(message, 'target'))) AS keyword,
    least(100, greatest(1, JSONExtract(message, 'sap', 'UInt32'))) AS sap,
    now() AS refreshed_at,
    now() AS created_at
FROM queue_raw_sap_results
WHERE JSONHas(message, 'target') AND JSONHas(message, 'country');
    

-- write to saps table
DROP VIEW IF EXISTS mv_consumer_sap_results_to_saps;
CREATE MATERIALIZED VIEW mv_consumer_sap_results_to_saps
TO remote_buffer_saps
AS
SELECT
    JSONExtractString(message, 'country') AS country_id,
    lower(trim(JSONExtractString(message, 'target'))) AS keyword,
    least(100, greatest(1, JSONExtract(message, 'sap', 'UInt32'))) AS sap,
    now() AS refreshed_at,
    now() AS created_at
FROM queue_raw_sap_results
WHERE JSONHas(message, 'target') AND JSONHas(message, 'country');


-- SELECTS
WITH
    (SELECT count() FROM buffer_queue_raw_sap_results) AS buf,
    (SELECT count() FROM queue_raw_sap_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT COUNT() FROM buffer_queue_raw_sap_results;
SELECT COUNT() FROM queue_raw_sap_results;

-- select remote check
SELECT count() FROM remote_buffer_saps WHERE created_at > NOW() - INTERVAL 5 MINUTE;
SELECT count() FROM remote_buffer_keywords_saps WHERE created_at > NOW() - INTERVAL 5 MINUTE;