SELECT * 
FROM ranks
WHERE true
	AND appstore_id = 1
	AND country_id = 'US'
	AND keyword = 'casino'
	AND package = 'com.grandcashslots.free.gp'
ORDER BY refreshed_at
