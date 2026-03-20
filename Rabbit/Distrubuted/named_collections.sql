-- check
SELECT * FROM system.named_collections;

-- drop
DROP NAMED COLLECTION creds_shard_mv2;

-- rabiter->
CREATE NAMED COLLECTION creds_shard_mv AS	
	host = 'clickhouse-mv.appman-clickhouse-prod.svc.cluster.local',
    port = 9000,
    database = 'appman',
    user = 'keyapp',
    password = 'tQMV@BsfarLWWNddiU.!iJF7';

-- rabit
DROP NAMED COLLECTION creds_rabbit;
CREATE NAMED COLLECTION creds_rabbit AS
	rabbitmq_host_port = 'rabbit.appman-prod.svc.cluster.local:30924',
    database = 'appman',
    user = 'keyapp',
    password = 'tQMV@BsfarLWWNddiU.!iJF7';

-- mysql
DROP NAMED COLLECTION creds_mysql;
CREATE NAMED COLLECTION creds_mysql AS
	host = 'appman-db.appman-prod.svc.cluster.local',
	port = '3306',
    database = 'appman',
    user = 'appmadbuser',
    password = 'U8Yu.3S*A]t89XWO';

-- alter
ALTER NAMED COLLECTION creds_shard_mv SET port = 9000;
ALTER NAMED COLLECTION creds_shard_mv SET host = 'clickhouse-mv.appman-clickhouse-prod.svc.cluster.local';


--check settings
SELECT * FROM system.settings WHERE name LIKE '%named_collection%';

