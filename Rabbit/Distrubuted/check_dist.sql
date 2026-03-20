WITH
    (SELECT count() FROM buffer_keywords_ranks_appstore ) AS buf,
    (SELECT count() FROM keywords_ranks )        AS mt
SELECT buf - mt AS rows_in_buffer;

WITH
    (SELECT count() FROM buffer_keywords_ranks_playmarket ) AS buf,
    (SELECT count() FROM keywords_ranks )        AS mt
SELECT buf - mt AS rows_in_buffer;



SELECT appstore_id, count() FROM keywords_ranks WHERE created_at > NOW() - INTERVAL 15 MINUTE GROUP by appstore_id;

SELECT appstore_id, count() FROM dist_ranks WHERE created_at > NOW() - INTERVAL 15 MINUTE GROUP by appstore_id;

SELECT appstore_id, count() FROM apps WHERE created_at > NOW() - INTERVAL 15 MINUTE GROUP by appstore_id;

SELECT appstore_id, count() FROM keywords_suggests WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;

SELECT count() FROM buffer_keywords_ranks_appstore
WHERE created_at > NOW() - INTERVAL 5 MINUTE;


SELECT * FROM apps  WHERE appstore_id = 2 and country_id = 'BR' and package='1011270594';
SELECT * FROM apps WHERE created_at > NOW() - INTERVAL 5 MINUTE;

SELECT * FROM apps WHERE created_at > NOW() - INTERVAL 5 MINUTE and appstore_id=1;

SELECT * FROM keywords_ranks WHERE keyword = 'test priority 12345';


WITH
    (SELECT count() FROM buffer_apps_playmarket WHERE appstore_id = 1) AS buf,
    (SELECT count() FROM apps WHERE appstore_id = 1)        AS mt
SELECT buf - mt AS rows_in_buffer;

SELECT * FROM apps 
WHERE TRUE 
and appstore_id = 1
and refreshed_at = toDateTime(0)
order by created_at DESC

