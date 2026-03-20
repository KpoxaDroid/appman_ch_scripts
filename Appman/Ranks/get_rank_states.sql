WITH t AS
        (
SELECT
	arraySort(groupUniqArrayMerge(ranks)) AS sorted_hist
FROM
	dist_ranks_states
WHERE
	bucket = sipHash64('com.sr.eagle', 'vulture') % 60
	AND appstore_id = 1
	AND country_id = 'BA'
	AND package = 'com.sr.eagle'
	AND keyword = 'vulture'
GROUP BY
	appstore_id,
	country_id,
	package,
	keyword
        )
        SELECT
	elt.1 AS time_plot,
	elt.2 AS RANK
FROM
	t
ARRAY JOIN sorted_hist AS elt



SELECT  
	*
FROM
	ranks_latest_by_package 
WHERE
	appstore_id = 2
	AND country_id = 'CA'
	AND package = '6502670635'
	AND keyword = 'go tracker'

	SELECT  
	*
FROM
	ranks_latest_by_package 
WHERE
	appstore_id = 2
	AND country_id = 'CA'
	AND package = '6502670635'
	AND keyword = 'go tracker'
	

SELECT  
	refreshed_at, count(*) AS cnt
FROM
	ranks_latest_by_package 
WHERE refreshed_at  = today() 
	GROUP BY refreshed_at
	
	
SELECT  
	*
FROM
	keywords_ranks 
WHERE
	appstore_id = 1
	AND country_id = 'LU'
	AND keyword = 'taxi in luxembourg'
	

	
ALTER TABLE keywords_ranks
UPDATE refreshed_at  = now()
WHERE refreshed_at > now() 

ALTER TABLE appman.keywords_ranks 
UPDATE created_at='2025-12-23 16:15:28.000 +0200'
WHERE appstore_id=1 AND country_id='MX' AND keyword='+ معجم المعاني انجليزي عربي'


SELECT
	count(*)
FROM
	keywords_ranks
WHERE keyword like ' %' OR keyword like '% '

ORDER BY created_at  ASC

SELECT  
	*
FROM
	keywords_ranks
WHERE pr = 0
ORDER BY created_at  asc

AND pr_refreshed_at  > NOW() - INTERVAL 1 days

	
SELECT  
	*
FROM
	keywords_ranks
ORDER BY created_at  DESC 
LIMIT 100