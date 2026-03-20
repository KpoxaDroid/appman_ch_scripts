DROP VIEW IF EXISTS mv_queue_test_data;
DROP TABLE IF EXISTS queue_test_data;
DETACH TABLE rabbit_queue_test;
DROP TABLE IF EXISTS rabbit_queue_test;
ATTACH TABLE rabbit_queue_test;
DROP TABLE IF EXISTS rabbit_queue_test;
CREATE TABLE rabbit_queue_test
(
    message String          -- тело сообщения целиком
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit:5672',
    rabbitmq_format        = 'JSONAsString',  -- без попыток парсинга, любое содержимое :contentReference[oaicite:2]{index=2}
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать» :contentReference[oaicite:0]{index=0}
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
	rabbitmq_max_block_size = 10000,
	rabbitmq_flush_interval_ms = 5000,
    rabbitmq_queue_base    = 'PlaymarketStoreResults',     -- имя существующей очереди :contentReference[oaicite:1]{index=1}    
    rabbitmq_num_consumers = 1;          -- при необходимости можно увеличить
    
    

CREATE TABLE queue_test_data 
(
	message        String,
	target 	   	String,
	country_id String,
	exchange_name  String,
    channel_id     String,
    delivery_tag   UInt64,
    redelivered    UInt8,
    message_id     String,
    timestamp_raw  UInt64,
    received_at    DateTime   DEFAULT now()
) 
ENGINE = MergeTree
ORDER BY (received_at)
TTL received_at + INTERVAL 1 HOUR;


CREATE MATERIALIZED VIEW mv_queue_test_data TO queue_test_data       
AS
SELECT
    message,
    JSONExtractString(message, 'target')             AS target,
    JSONExtractString(message, 'country')             AS country_id,
    _exchange_name  AS exchange_name,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    _message_id     AS message_id,
    _timestamp      AS timestamp_raw,
    now()           AS received_at
FROM rabbit_queue_test;


select * from queue_test_data;