SELECT * FROM system.clusters WHERE cluster = 'appman_kuber';
SELECT * FROM system.distribution_queue;


-- KEEPER SHARD where all data is stored
DROP TABLE IF EXISTS buffer_apps;
DROP TABLE IF EXISTS buffer_saps;
DROP TABLE IF EXISTS buffer_keywords_ranks;
DROP TABLE IF EXISTS buffer_keywords_suggests;
DROP TABLE IF EXISTS buffer_keywords_saps;
DROP TABLE IF EXISTS buffer_keywords_languages;
DROP TABLE IF EXISTS buffer_apps_similar;
DROP TABLE IF EXISTS buffer_apps_ranked;
DROP TABLE IF EXISTS buffer_category_ranks_latest;
DROP TABLE IF EXISTS buffer_category_ranks_history;

-- APPS QUEUE
CREATE TABLE buffer_apps AS apps ENGINE = Buffer(currentDatabase(), apps, 8, 10, 60, 10000, 1000000, 200000, 20000000);
CREATE TABLE buffer_apps_similar AS apps_similar ENGINE = Buffer(currentDatabase(), apps_similar, 8, 10, 60, 10000, 1000000, 200000, 20000000);
CREATE TABLE buffer_apps_ranked AS apps_ranked ENGINE = Buffer(currentDatabase(), apps_ranked, 8, 20, 80, 50000, 1000000, 200000, 20000000);

-- SUGGEST QUEUE
CREATE TABLE buffer_keywords_suggests AS keywords_suggests ENGINE = Buffer(currentDatabase(), keywords_suggests, 16, 30, 300, 10000, 1000000, 200000, 20000000);

-- SAP QUEUE
CREATE TABLE buffer_saps AS saps ENGINE = Buffer(currentDatabase(), saps, 16, 30, 300, 10000, 1000000, 200000, 20000000);
CREATE TABLE buffer_keywords_saps AS keywords_saps ENGINE = Buffer(currentDatabase(), keywords_saps, 16, 30, 300, 10000, 1000000, 200000, 20000000);

--LANGUAGE QUEUE
CREATE TABLE buffer_keywords_languages AS keywords_languages ENGINE = Buffer(currentDatabase(), keywords_languages, 16, 30, 300, 10000, 1000000, 200000, 20000000);

--CATEGORY RANKS QUEUE
CREATE TABLE buffer_category_ranks_history AS category_ranks_history ENGINE = Buffer(currentDatabase(), category_ranks_history, 16, 30, 300, 10000, 1000000, 200000, 20000000);
CREATE TABLE buffer_category_ranks_latest AS category_ranks_latest ENGINE = Buffer(currentDatabase(), category_ranks_latest, 16, 30, 300, 10000, 1000000, 200000, 20000000);
CREATE TABLE buffer_category_ranks AS category_ranks ENGINE = Buffer(currentDatabase(), category_ranks, 16, 30, 300, 10000, 1000000, 200000, 20000000);

-- RANK QUEUE
DROP TABLE IF EXISTS buffer_ranks;
--CREATE TABLE buffer_ranks AS dist_ranks ENGINE = Buffer(currentDatabase(), dist_ranks, 8, 20, 80, 1000000, 500000000, 85000, 85000000000);
CREATE TABLE buffer_ranks (
    appstore_id UInt8 CODEC(LZ4),
    country_id LowCardinality(FixedString(2)) CODEC(LZ4),
    package String CODEC(LZ4),
    keyword String CODEC(LZ4),
    rank UInt8 CODEC(NONE),
    refreshed_at Date CODEC(Delta(2), ZSTD(1)),
    created_at DateTime DEFAULT now() CODEC(Delta(4), ZSTD(3))
) ENGINE = Buffer('appman', 'dist_ranks', 8, 20, 80, 1000000, 500000000, 85000, 85000000000);
    

CREATE TABLE buffer_keywords_ranks AS keywords_ranks ENGINE = Buffer(currentDatabase(), keywords_ranks, 8, 20, 300, 10000, 1000000, 200000, 20000000);

DROP TABLE IF EXISTS buffer_ranks_local;
CREATE TABLE buffer_ranks_local AS ranks_local ENGINE = Buffer(currentDatabase(), ranks_local, 8, 20, 80, 1000000, 500000000, 85000, 85000000000);
