INSERT INTO remote_apps_similar
SELECT * FROM apps_similar where appstore_id=2
SETTINGS max_execution_time = 0,
	parts_to_delay_insert = 2000,
	parts_to_throw_insert = 10000,
	max_partitions_per_insert_block = 10000,
	max_insert_block_size = 20048576,
	min_insert_block_size_rows = 2262144,
	optimize_on_insert = 1;

select count(1) FROM apps FINAL;
select count(1) FROM remote_apps FINAL;

WITH
    (select count(1) FROM apps FINAL) AS total,
    (select count(1) FROM remote_apps FINAL)        AS remote
SELECT total - remote AS cnt, round(remote/total * 100,1) as pct;

