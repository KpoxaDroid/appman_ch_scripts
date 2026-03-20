--'rank_prioritization_refreshing' => [0 => 1, 1 => 0, 2 => 180, 3 => 30, 4 => 14, 5 => 14, 6 => 14, 7 => 14, 8 => 14, 9 => 14, 10 => 7],
-- 'rank_priority_refreshing_invalidate_interval' => 30,

SELECT
SUM(pr = 0) as pr0,
SUM(pr = 2 AND pr_refreshed_at < NOW() - INTERVAL 180 DAY) as pr2,
SUM(pr = 3 AND pr_refreshed_at < NOW() - INTERVAL 30 DAY) as pr3,
SUM(pr = 4 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr4,
SUM(pr = 5 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr5,
SUM(pr = 6 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr6,
SUM(pr = 7 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr7,
SUM(pr = 8 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr8,
SUM(pr = 9 AND pr_refreshed_at < NOW() - INTERVAL 14 DAY) as pr9,
SUM(pr = 10 AND pr_refreshed_at < NOW() - INTERVAL 7 DAY) as pr10
FROM
	keywords_ranks FINAL
	

SELECT count(1) as pr0 FROM keywords_ranks FINAL WHERE pr = 0 and refreshed_at > 0;


---
SELECT
    count(1) AS cnt
FROM keywords_ranks
ANY INNER JOIN keywords_saps
    ON keywords_saps.country_id = keywords_ranks.country_id
   AND keywords_saps.keyword = keywords_ranks.keyword
WHERE
    keywords_saps.sap != 0
    AND keywords_ranks.pr NOT IN (10, 1);
	

-- MAIN query for PrioritizationBAtch 20.03.2026
SELECT
	pr, count()
FROM
	keywords_ranks FINAL  ANY
LEFT JOIN `lock_keywords_ranks` ON
	`lock_keywords_ranks`.`appstore_id` = `appstore_id`
	AND `lock_keywords_ranks`.`country_id` = `country_id`
	AND `lock_keywords_ranks`.`keyword` = `keyword`
WHERE
	`lock_keywords_ranks`.`appstore_id` = 0
	AND `keywords_ranks`.`pr` NOT IN (1, 10)
	AND ((pr = 0
		AND pr_refreshed_at < NOW() - INTERVAL 1 DAY)
	OR (pr = 2
		AND pr_refreshed_at < NOW() - INTERVAL 180 DAY)
	OR (pr = 3
		AND pr_refreshed_at < NOW() - INTERVAL 30 DAY)
	OR (pr = 4
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 5
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 6
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 7
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 8
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 9
		AND pr_refreshed_at < NOW() - INTERVAL 14 DAY)
	OR (pr = 10
		AND pr_refreshed_at < NOW() - INTERVAL 7 DAY))
GROUP BY pr