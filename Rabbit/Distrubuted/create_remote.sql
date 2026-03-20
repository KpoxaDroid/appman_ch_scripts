SELECT * FROM system.clusters WHERE cluster = 'appman_kuber'; 
SELECT * FROM system.distribution_queue;

DROP TABLE IF EXISTS remote_buffer_apps;
DROP TABLE IF EXISTS remote_buffer_apps_similar;
DROP TABLE IF EXISTS remote_buffer_apps_ranked;
DROP TABLE IF EXISTS remote_buffer_saps;
DROP TABLE IF EXISTS remote_buffer_keywords_ranks;
DROP TABLE IF EXISTS remote_buffer_keywords_suggests;
DROP TABLE IF EXISTS remote_buffer_keywords_saps;
DROP TABLE IF EXISTS remote_buffer_ranks_latest;
DROP TABLE IF EXISTS remote_buffer_keywords_languages;
DROP TABLE IF EXISTS remote_buffer_category_ranks_latest;
DROP TABLE IF EXISTS remote_buffer_category_ranks;
DROP TABLE IF EXISTS remote_buffer_category_ranks_history;

-- crete removes
CREATE TABLE remote_buffer_apps AS remote(creds_shard_mv, table = 'buffer_apps');
CREATE TABLE remote_buffer_apps_similar AS remote(creds_shard_mv, table = 'buffer_apps_similar');
CREATE TABLE remote_buffer_apps_ranked AS remote(creds_shard_mv, table = 'buffer_apps_ranked');
CREATE TABLE remote_buffer_saps AS remote(creds_shard_mv, table = 'buffer_saps');
CREATE TABLE remote_buffer_keywords_ranks AS remote(creds_shard_mv, table = 'buffer_keywords_ranks');
CREATE TABLE remote_buffer_keywords_suggests AS remote(creds_shard_mv, table = 'buffer_keywords_suggests');
CREATE TABLE remote_buffer_keywords_saps AS remote(creds_shard_mv, table = 'buffer_keywords_saps');
CREATE TABLE remote_buffer_ranks_latest_by_keyword AS remote(creds_shard_mv, table = 'buffer_ranks_latest_by_keyword');
CREATE TABLE remote_buffer_ranks_latest_by_package AS remote(creds_shard_mv, table = 'buffer_ranks_latest_by_package');
CREATE TABLE remote_buffer_keywords_languages AS remote(creds_shard_mv, table = 'buffer_keywords_languages');
CREATE TABLE remote_buffer_category_ranks_latest AS remote(creds_shard_mv, table = 'buffer_category_ranks_latest');
CREATE TABLE remote_buffer_category_ranks_history AS remote(creds_shard_mv, table = 'buffer_category_ranks_history');
CREATE TABLE remote_buffer_category_ranks AS remote(creds_shard_mv, table = 'buffer_category_ranks');
