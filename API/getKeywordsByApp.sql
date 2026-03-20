SELECT keyword, argMax(rank, refreshed_at) as keyword_rank
FROM ranks r
INNER JOIN keywords_ranks kr on kr.appstore_id = r.appstore_id AND kr.country_id = r.country_id AND kr.keyword = r.keyword
WHERE true
	AND appstore_id = 1
	AND country_id = 'US'	
	AND package = 'com.grandcashslots.free.gp'
	AND rank > 0
	AND kr.pr > 2
GROUP BY keyword
ORDER BY keyword_rank
LIMIT 500
