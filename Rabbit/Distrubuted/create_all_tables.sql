--- CREATE APPMAN TABLES---

CREATE TABLE IF NOT EXISTS apps (
`appstore_id` LowCardinality(UInt8),
`country_id` LowCardinality(FixedString(2)),
`package` String,
`is_alive` LowCardinality(UInt8),
`title` Nullable(String),
`developer_name` Nullable(String),
`developer_id` Nullable(String),
`developer_url` Nullable(String),
`bundleId` Nullable(String),
`currency` LowCardinality(Nullable(FixedString(3))),
`price` Nullable(Float32),
`last_updated_date` Nullable(String),
`release_date` Nullable(String),
`version` Nullable(String),
`content_rating` LowCardinality(Nullable(String)),
`release_notes` Nullable(String),
`icon` Nullable(String),
`icon_url` Nullable(String),
`description` Nullable(String),
`primary_category` LowCardinality(Nullable(String)),
`downloads` Nullable(UInt32),
`downloads_string_format` Nullable(String),
`primary_genre_id` LowCardinality(Nullable(UInt32)),
`file_size_bytes` Nullable(UInt64),
`rating` Nullable(Float32),
`user_rating_count` Nullable(UInt32),
`minimum_version` Nullable(String),
`refreshed_at` DateTime DEFAULT toDateTime(0),
`created_at` DateTime DEFAULT now(),
INDEX idx_package package TYPE bloom_filter(0.01) GRANULARITY 64,
INDEX idx_developer_name developer_name TYPE bloom_filter(0.01) GRANULARITY 64,
INDEX idx_is_alive is_alive TYPE set (2) GRANULARITY 1,
INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
INDEX idx_title title TYPE bloom_filter(0.01) GRANULARITY 64
)
ENGINE = ReplacingMergeTree(refreshed_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, package)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 600;

-- ClickhouseAppman.keywords_ranks definition
CREATE TABLE IF NOT EXISTS keywords_ranks (
	`appstore_id` LowCardinality(UInt8),
	`country_id` LowCardinality(FixedString(2)),
	`keyword` String,
	`pr` LowCardinality(UInt8),
	`refreshed_at` DateTime DEFAULT toDateTime(0),
	`created_at` DateTime DEFAULT now(),
	`pr_refreshed_at` DateTime DEFAULT toDateTime(0),
	INDEX idx_keyword keyword TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64,
	INDEX idx_pr pr TYPE set(10) GRANULARITY 64,
	INDEX idx_pr_refreshed_at pr_refreshed_at TYPE minmax GRANULARITY 64
)
ENGINE = ReplacingMergeTree(refreshed_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, keyword)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 600;

-- ClickhouseAppman.keywords_saps definition
CREATE TABLE IF NOT EXISTS keywords_saps
(
	`country_id` LowCardinality(FixedString(2)),
	`keyword` String,
	`refreshed_at` DateTime DEFAULT toDateTime(0),
	`created_at` DateTime DEFAULT now(),
	`sap` LowCardinality(UInt8) DEFAULT 0,
	INDEX idx_keyword keyword TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64,
	INDEX idx_sap sap TYPE set(100) GRANULARITY 64
)
ENGINE = ReplacingMergeTree(refreshed_at)
PARTITION BY country_id
ORDER BY (country_id, keyword)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 600;

-- ClickhouseAppman.keywords_suggests definition
CREATE TABLE IF NOT EXISTS keywords_suggests
(
	`appstore_id` LowCardinality(UInt8),
	`country_id` LowCardinality(FixedString(2)),
	`keyword` String,
	`refreshed_at` DateTime DEFAULT toDateTime(0),
	`created_at` DateTime DEFAULT now(),
	INDEX idx_keyword keyword TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64
)
ENGINE = ReplacingMergeTree(refreshed_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, keyword)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 2600;

-- ClickhouseAppman.ranks definition
CREATE TABLE IF NOT EXISTS ranks (
	appstore_id LowCardinality(UInt8),
	country_id LowCardinality(FixedString(2)),
	keyword String,
	package String,
	rank LowCardinality(UInt8),
	refreshed_at Date,
	created_at DateTime DEFAULT now(),	
	INDEX idx_keyword keyword TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_package package TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64,
	INDEX idx_rank rank TYPE SET(255) GRANULARITY 64
)
ENGINE = ReplacingMergeTree(created_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, package, keyword, refreshed_at)
SETTINGS index_granularity = 4096;

CREATE TABLE IF NOT EXISTS saps
(
	`country_id` LowCardinality(FixedString(2)),
	`keyword` String,
	`sap` LowCardinality(UInt8),
	`refreshed_at` Date,
	`created_at` DateTime DEFAULT now(),
	INDEX idx_keyword keyword TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_refreshed_at refreshed_at TYPE minmax GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64,
	INDEX idx_sap sap TYPE set(100) GRANULARITY 64
)
ENGINE = ReplacingMergeTree(created_at)
PARTITION BY (country_id, toYYYYMMDD(refreshed_at))
ORDER BY (country_id, keyword, refreshed_at) TTL refreshed_at + toIntervalYear(3)
SETTINGS index_granularity = 4096;


-- ClickhouseAppman.apps_similar definition
CREATE TABLE IF NOT EXISTS apps_similar (
	appstore_id LowCardinality(UInt8),
	country_id LowCardinality(FixedString(2)),
	package String,
	package_similar String,
	created_at DateTime DEFAULT now(),	
	INDEX idx_package package TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_package_similar package_similar TYPE bloom_filter(0.01) GRANULARITY 64,
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64
)
ENGINE = ReplacingMergeTree(created_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, package, package_similar)
TTL created_at + toIntervalMonth(1)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 600;

-- ClickhouseAppman.apps_ranked definition
CREATE TABLE IF NOT EXISTS apps_ranked (
	appstore_id LowCardinality(UInt8),
	country_id LowCardinality(FixedString(2)),
	package String,
	created_at DateTime DEFAULT now(),	
	INDEX idx_created_at created_at TYPE minmax GRANULARITY 64
)
ENGINE = ReplacingMergeTree(created_at)
PARTITION BY (appstore_id, country_id)
ORDER BY (appstore_id, country_id, package)
TTL created_at + toIntervalHour(24)
SETTINGS 
	index_granularity = 4096,
	min_age_to_force_merge_seconds = 600;

-- ClickhouseAppman.ranks_local definition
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