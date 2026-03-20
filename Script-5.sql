ALTER TABLE appman.keywords_ranks 
UPDATE created_at='2025-12-23 16:15:28.000 +0200'
WHERE appstore_id=1 AND country_id='MX' AND keyword='+ معجم المعاني انجليزي عربي'

	
SELECT  
	*
FROM
	keywords_ranks
WHERE 
 	appstore_id  = 1
 	AND country_id  = 'DE'
 	AND keyword = 'rollxo'
 	--AND keyword = 'casino echtgeld'

 	


SELECT  
*
FROM
	keywords_saps
where sap = 0
ORDER BY created_at  ASC 
LIMIT 100

