DROP VIEW IF EXISTS mv_queue_raw_playmarket_appinfo_results;
DROP VIEW IF EXISTS mv_consumer_playmarket_appinfo_results;
SELECT sleep(3);
DROP TABLE IF EXISTS rabbit_consumer_playmarket_appinfo_results;
DROP TABLE IF EXISTS buffer_queue_raw_playmarket_appinfo_results;
DROP TABLE IF EXISTS queue_raw_playmarket_appinfo_results;

CREATE TABLE rabbit_consumer_playmarket_appinfo_results
(
    message String
)
ENGINE = RabbitMQ
SETTINGS
    rabbitmq_host_port     = 'rabbit:5672',
    rabbitmq_format        = 'JSONAsString',  
    rabbitmq_queue_consume = 1,          -- «подключиться, ничего не создавать»
    rabbitmq_commit_on_select = 1,		 -- change this to auto ack messages
    rabbitmq_queue_base    = 'PlaymarketAppInfoResults',     -- имя существующей очереди     
    rabbitmq_max_block_size = 100000,	 -- messages read		
	rabbitmq_flush_interval_ms = 30000,  -- ms
	rabbitmq_num_consumers = 1;                  

-- table to store RAW queue mesages
CREATE TABLE queue_raw_playmarket_appinfo_results 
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
CREATE TABLE buffer_queue_raw_playmarket_appinfo_results
AS queue_raw_playmarket_appinfo_results
ENGINE = Buffer(currentDatabase(), 'queue_raw_playmarket_appinfo_results', 8, 10, 300, 50000, 10000000, 1000, 100000000000);


-- mv to store RAW queue mesages
CREATE MATERIALIZED VIEW mv_queue_raw_playmarket_appinfo_results
TO buffer_queue_raw_playmarket_appinfo_results
AS
SELECT
    message,
    _channel_id     AS channel_id,
    _delivery_tag   AS delivery_tag,
    _redelivered    AS redelivered,
    now()           AS received_at
FROM rabbit_consumer_playmarket_appinfo_results;

-- MAIN MV ---   
SELECT sleep(1);

-- buffer
CREATE TABLE IF NOT EXISTS buffer_apps_playmarket AS apps ENGINE = Buffer(currentDatabase(), apps, 16, 30, 300, 10000, 1000000, 20000, 20000000);

-- mv to buffer
DROP VIEW IF EXISTS mv_consumer_playmarket_appinfo_results;
CREATE MATERIALIZED VIEW mv_consumer_playmarket_appinfo_results
TO buffer_apps_playmarket
AS
SELECT
    1                                            			AS appstore_id,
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
	NULLIf(JSONExtract(message, 'UserRatingCount', 'Nullable(UInt32)'), 0) AS user_rating_count,
	-- dates
	toDate(parseDateTimeBestEffortOrNull(JSONExtractString(message, 'LastUpdatedDate'))) AS last_updated_date,
	toDate(parseDateTimeBestEffortOrNull(JSONExtractString(message, 'ReleaseDate')))     AS release_date
FROM queue_raw_playmarket_appinfo_results
WHERE JSONHas(message, 'country') AND JSONHas(message, 'target');

--***************** SELECTS ***************** 

WITH
    (SELECT count() FROM buffer_queue_raw_playmarket_appinfo_results) AS buf,
    (SELECT count() FROM queue_raw_playmarket_appinfo_results)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT COUNT() FROM queue_raw_playmarket_appinfo_results;
SELECT COUNT() FROM apps WHERE appstore_id = 1;