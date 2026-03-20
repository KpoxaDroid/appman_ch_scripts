ALTER TABLE appman.lock_apps MODIFY TTL created_at + toIntervalDay(1);
ALTER TABLE appman.lock_apps MATERIALIZE TTL;


ALTER TABLE appman.lock_keywords_saps MODIFY TTL created_at + toIntervalDay(2);
ALTER TABLE appman.lock_keywords_saps MATERIALIZE TTL;
