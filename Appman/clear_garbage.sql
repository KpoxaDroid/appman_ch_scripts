-- APPSTORE CHECK---
ALTER table apps DELETE where appstore_id NOT IN(1,2);
ALTER table apps_ranked DELETE where appstore_id NOT IN(1,2);
ALTER table keywords_ranks DELETE where appstore_id NOT IN(1,2);
ALTER table keywords_suggests DELETE where appstore_id NOT IN(1,2);
ALTER table ranks_latest_by_keyword DELETE where appstore_id NOT IN(1,2);
ALTER table ranks_latest_by_package DELETE where appstore_id NOT IN(1,2);
--ALTER table ranks DELETE where appstore_id NOT IN(1,2);


-- DELETED_KEYWORD
--SELECT count(1) as cnt  FROM keywords_saps WHERE  keyword LIKE 'http://%' OR keyword LIKE 'HTTP://%';
ALTER table keywords_ranks DELETE where keyword LIKE 'deleted_keyword_%' OR keyword LIKE 'DELETED_KEYWORD_%';
ALTER table keywords_suggests DELETE where keyword LIKE 'deleted_keyword_%' OR keyword LIKE 'DELETED_KEYWORD_%';
ALTER table keywords_saps DELETE where keyword LIKE 'deleted_keyword_%' OR keyword LIKE 'DELETED_KEYWORD_%';
ALTER table keywords_languages DELETE where keyword LIKE 'deleted_keyword_%' OR keyword LIKE 'DELETED_KEYWORD_%';
ALTER table keywords_ranks DELETE where keyword LIKE 'http://%' OR keyword LIKE 'HTTP://%';
ALTER table keywords_suggests DELETE where keyword LIKE 'http://%' OR keyword LIKE 'HTTP://%';
ALTER table keywords_saps DELETE where keyword LIKE 'http://%' OR keyword LIKE 'HTTP://%';
ALTER table keywords_languages DELETE where keyword LIKE 'http://%' OR keyword LIKE 'HTTP://%';
ALTER table keywords_ranks DELETE where keyword LIKE 'https://%' OR keyword LIKE 'HTTPS://%';
ALTER table keywords_suggests DELETE where keyword LIKE 'https://%' OR keyword LIKE 'HTTPS://%';
ALTER table keywords_saps DELETE where keyword LIKE 'https://%' OR keyword LIKE 'HTTPS://%';
ALTER table keywords_languages DELETE where keyword LIKE 'https://%' OR keyword LIKE 'HTTPS://%';
ALTER table keywords_ranks DELETE WHERE keyword like ' %' OR keyword like '% ';
ALTER table keywords_saps DELETE WHERE keyword like ' %' OR keyword like '% ';
ALTER table keywords_languages DELETE WHERE keyword like ' %' OR keyword like '% ';


-- 5 spaces and more
--SELECT * FROM keywords_suggests WHERE length(keyword) - length(replace(keyword, ' ', '')) >= 5;
ALTER table keywords_ranks DELETE WHERE length(keyword) - length(replace(keyword, ' ', '')) >= 5 and pr < 2;
ALTER table keywords_suggests DELETE WHERE length(keyword) - length(replace(keyword, ' ', '')) >= 5;
ALTER table keywords_saps DELETE WHERE length(keyword) - length(replace(keyword, ' ', '')) >= 5 and sap <= 5;

-- 5 spaces and more
--SELECT * FROM keywords_ranks WHERE length(keyword) = 1;
ALTER table keywords_ranks DELETE WHERE length(keyword) <= 1;
ALTER table keywords_suggests DELETE WHERE length(keyword) <= 1;
ALTER table keywords_saps DELETE WHERE length(keyword) <= 1;
ALTER table keywords_languages DELETE WHERE length(keyword) <= 1;

