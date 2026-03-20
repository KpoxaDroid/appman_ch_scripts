	
SELECT  
	*
FROM
	keywords_ranks 
WHERE 
 	appstore_id  = 1
 	AND country_id  = 'BA'
 	AND keyword = 'vulture'
 	
 	
SELECT  
	*
FROM
	dist_ranks 
WHERE 
 	appstore_id  = 1
 	AND country_id  = 'BA'
 	AND keyword = 'vulture'

 	
SELECT  
	*
FROM
	keywords_ranks
WHERE



SELECT appstore_id, count() FROM keywords_ranks WHERE created_at > NOW() - INTERVAL 5 MINUTE GROUP by appstore_id;


SELECT count() FROM keywords_ranks WHERE created_at > NOW() - INTERVAL 1 HOUR;

