ALTER TABLE appman.ranks_local
MODIFY TTL created_at + toIntervalHour(2);