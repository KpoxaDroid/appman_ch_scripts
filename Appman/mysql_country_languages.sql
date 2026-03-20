DROP TABLE mysql_country_languages;
CREATE TABLE mysql_country_languages
ENGINE = MySQL(
    creds_mysql,
    table = 'country_languages'
);

DROP TABLE country_languages;
CREATE TABLE country_languages 
(
    country_id 	String,    
    languages 	Array(String) DEFAULT [],
    created_at	DateTime   DEFAULT now(),
    INDEX idx_country_id country_id TYPE set(100) GRANULARITY 1,
    INDEX idx_languages languages TYPE bloom_filter GRANULARITY 64
)
ENGINE = MergeTree
ORDER BY (country_id)
SETTINGS index_granularity = 8192;

--DROP VIEW mv_country_languages ;
--CREATE MATERIALIZED VIEW mv_country_languages TO country_languages AS
--SELECT * FROM mysql_country_languages;

-- FILL DATA
TRUNCATE country_languages;
INSERT INTO country_languages 
SELECT country_id, groupArray(language_id), now() FROM mysql_country_languages GROUP by country_id;

-- SELECT
SELECT * FROM country_languages where country_id = 'ZA' ;