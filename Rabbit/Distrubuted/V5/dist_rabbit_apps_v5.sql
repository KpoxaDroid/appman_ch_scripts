DROP VIEW IF EXISTS mv_queue_raw_playmarket_appinfo_results;
DROP VIEW IF EXISTS mv_queue_raw_appstore_appinfo_results;
SELECT sleep(3);

-- CREATE MAIN TABLES ----
DROP TABLE IF EXISTS rabbit_consumer_appstore_appinfo_results;
CREATE TABLE rabbit_consumer_appstore_appinfo_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'AppstoreAppInfoResults',     -- имя существующей очереди     
    rabbitmq_max_block_size = 50000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;

DROP TABLE IF EXISTS rabbit_consumer_playmarket_appinfo_results;
CREATE TABLE rabbit_consumer_playmarket_appinfo_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
	rabbitmq_host_port     = 'rabbit.appman-prod.svc.cluster.local:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'PlaymarketAppInfoResults',     -- имя существующей очереди     
    rabbitmq_max_block_size = 50000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1,
	rabbitmq_skip_broken_messages = 1;    


-- table to store RAW queue mesages
DROP TABLE IF EXISTS queue_raw_appinfo_results;
CREATE TABLE queue_raw_appinfo_results 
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
DROP TABLE IF EXISTS buffer_queue_raw_appinfo_results;
CREATE TABLE buffer_queue_raw_appinfo_results
AS queue_raw_appinfo_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_appinfo_results', 8, 10, 60, 10000, 10000000, 1000, 100000000000);

-- MV TO CONSUMERS ---
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_appinfo_results
TO buffer_queue_raw_appinfo_results
AS
SELECT
	1 				AS appstore_id,       
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_appinfo_results;

CREATE MATERIALIZED VIEW mv_queue_raw_appstore_appinfo_results
TO buffer_queue_raw_appinfo_results
AS
SELECT
	2 				AS appstore_id,
	message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_appstore_appinfo_results;

-- MAIN MV ---   
SELECT sleep(1);

-- mv to buffer
DROP VIEW IF EXISTS mv_consumer_appinfo_results_to_apps;
CREATE MATERIALIZED VIEW mv_consumer_appinfo_results_to_apps
TO remote_buffer_apps
AS
SELECT
    appstore_id                                           	AS appstore_id,
    JSONExtractString(message, 'country')                 	AS country_id,
    JSONExtractString(message, 'target')					AS package,
    if(JSONExtractBool(message, 'IsAlive'), 1, 0)			AS is_alive,
    now()                                                   AS refreshed_at,
    now()                                                   AS created_at,
    NULLIf(JSONExtractString(message, 'Name'), '')			AS title,
	NULLIf(JSONExtractString(message, 'Icon'), '') 			AS icon,        
    NULLIf(JSONExtractString(message, 'BundleId'), '')      AS bundleId,
	NULLIf(JSONExtractString(message, 'ContentRating'), '') AS content_rating,
	NULLIf(JSONExtractString(message, 'Currency'), '') 		AS currency,
    NULLIf(JSONExtractString(message, 'Description'), '')	AS description,
	NULLIf(JSONExtractString(message, 'DeveloperId'), '')	AS developer_id,
	NULLIf(JSONExtractString(message, 'DeveloperName'), '') AS developer_name,
    NULLIf(coalesce(
      JSONExtractString(message, 'DeveloperUrl'),
      JSONExtractString(message, 'DeveloperWeb')
    ), '')                                                  AS developer_url,		
	NULLIf(JSONExtractString(message, 'DownloadsStringFormat'), '') AS downloads_string_format,
	NULLIf(JSONExtractString(message, 'PrimaryCategory'),'')          AS primary_category,
    NULLIf(JSONExtractString(message, 'ReleaseNotes'), '')	AS release_notes,
    NULLIf(JSONExtractString(message, 'Version'), '')	AS version,
    coalesce(
      NULLIf(JSONExtractString(message, 'MinimumOsVersion'), ''),
      NULLIf(JSONExtractString(message, 'MinimumAndroidAPI'), '')
    )                                                      AS minimum_version,
	-- floats
	coalesce(
	    NULLIf(JSONExtract(message, 'Price',      'Nullable(Float32)'), 0.0),
	    NULLIf(JSONExtract(message, 'PriceExact', 'Nullable(Float32)'), 0.0) / 1000000.0
	) 													AS price,
	-- extract ints
    NULLIf(JSONExtract(message, 'Downloads', 'Nullable(UInt32)'), 0) AS downloads,
	NULLIf(JSONExtract(message, 'PrimaryGenreId', 'Nullable(UInt32)'), 0) AS primary_genre_id,
	NULLIf(JSONExtract(message, 'Rating', 'Nullable(Float32)'), 0.0) AS rating,
	--NULLIf(JSONExtract(message, 'FileSizeBytes', 'Nullable(UInt32)'), 0) AS file_size_bytes,
	NULLIf(JSONExtract(message, 'UserRatingCount', 'Nullable(UInt32)'), 0) AS user_rating_count,
	-- dates
	toDate(parseDateTimeBestEffortOrNull(JSONExtractString(message, 'LastUpdatedDate'))) AS last_updated_date,
	toDate(parseDateTimeBestEffortOrNull(JSONExtractString(message, 'ReleaseDate')))     AS release_date
FROM queue_raw_appinfo_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target')
SETTINGS
	parts_to_delay_insert = 10000,
	parts_to_throw_insert = 20000,
	max_partitions_per_insert_block = 10000;


-- apps similar_mv
DROP VIEW IF EXISTS mv_consumer_appinfo_results_to_apps_similar;
CREATE MATERIALIZED VIEW mv_consumer_appinfo_results_to_apps_similar
TO remote_buffer_apps_similar
AS
SELECT
    appstore_id, 
    JSONExtractString(message, 'country') AS country_id,
    JSONExtractString(message, 'target') AS package,
    arrayJoin(arrayFilter(x -> length(x) > 0, arrayResize(JSONExtract(message, 'SimilarApps', 'Array(String)'), 6))) AS package_similar,
    now() AS created_at
FROM queue_raw_appinfo_results
WHERE JSONHas(message, 'country') AND  JSONHas(message, 'target')
SETTINGS
	max_partitions_per_insert_block = 0,    
	max_insert_block_size = 1048576, -- Ensure large blocks are processed (1MB by default)
    max_threads = 8; -- Use a reasonable number of threads for the processing step (adjust based on CPU cores)
    
    
-- SELECTS
WITH
    (SELECT count() FROM buffer_queue_raw_appinfo_results) AS buf,
    (SELECT count() FROM queue_raw_appinfo_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT appstore_id, COUNT() FROM buffer_queue_raw_appinfo_results GROUP by appstore_id;
SELECT appstore_id, COUNT() FROM queue_raw_appinfo_results GROUP by appstore_id;

-- select remote check
SELECT appstore_id, count() FROM remote_buffer_apps WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;
SELECT appstore_id, count() FROM remote_buffer_apps_similar WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;