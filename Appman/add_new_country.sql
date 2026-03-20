INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'IE', 'abcdefghijklmnopqrstuvwxyzáéíóú0123456789'),
(2, 'IE', 'abcdefghijklmnopqrstuvwxyzáéíóú0123456789'),
(1, 'IE', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'IE', 'abcdefghijklmnopqrstuvwxyz0123456789');



INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'AE', 'ابتثجحخدذرزسشصضطظعغفقكلمنهوىي'),
(2, 'AE', 'ابتثجحخدذرزسشصضطظعغفقكلمنهوىي');

INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'PE', 'abcdefghijklmnopqrstuvwxyzáéíóúüñ0123456789'),
(2, 'PE', 'abcdefghijklmnopqrstuvwxyzáéíóúüñ0123456789'),
(1, 'PE', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'PE', 'abcdefghijklmnopqrstuvwxyz0123456789');

INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'AR', 'abcdefghijklmnopqrstuvwxyzáéíóúüñ0123456789'),
(2, 'AR', 'abcdefghijklmnopqrstuvwxyzáéíóúüñ0123456789'),
(1, 'AR', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'AR', 'abcdefghijklmnopqrstuvwxyz0123456789');


INSERT INTO keywords_suggests (appstore_id, country_id, keyword)
VALUES 
(1, 'NL', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'NL', 'abcdefghijklmnopqrstuvwxyz0123456789');

INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'BD', 'অআইঈউঊঋএঐওঔকখগঘঙচছজঝঞটঠডঢণতথদধনপফবভমযরলশষসহড়ঢ়য়০১২৩৪৫৬৭৮৯'),
(2, 'BD', 'অআইঈউঊঋএঐওঔকখগঘঙচছজঝঞটঠডঢণতথদধনপফবভমযরলশষসহড়ঢ়য়০১২৩৪৫৬৭৮৯'),
(1, 'BD', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'BD', 'abcdefghijklmnopqrstuvwxyz0123456789');


INSERT INTO keywords_suggests (appstore_id, country_id, keyword)
VALUES 
(1, 'UA', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'UA', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(1, 'UA', 'абвгґдеєжзиіїклмнопрстуфхцчшщюя0123456789'),
(2, 'UA', 'абвгґдеєжзиіїклмнопрстуфхцчшщюя0123456789'),
(1, 'UA', 'абвгдеёжзиийклмнопрстуфхцчшщыэюя0123456789'),
(2, 'UA', 'абвгдеёжзиийклмнопрстуфхцчшщыэюя0123456789');

INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'TH', 'กขคฆงจฉชซฌญฎฏฐฑฒณดตถทธนบปผฝพฟภมยรฤลฦวศษสหฬอฮ0123456789'),
(2, 'TH', 'กขคฆงจฉชซฌญฎฏฐฑฒณดตถทธนบปผฝพฟภมยรฤลฦวศษสหฬอฮ0123456789'),
(1, 'TH', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'TH', 'abcdefghijklmnopqrstuvwxyz0123456789');


INSERT INTO keywords_suggests (appstore_id, country_id, keyword) 
VALUES 
(1, 'PT', 'abcdefghijklmnopqrstuvwxyzáàâãçéêíóôõú0123456789'),
(2, 'PT', 'abcdefghijklmnopqrstuvwxyzáàâãçéêíóôõú0123456789'),
(1, 'PT', 'abcdefghijklmnopqrstuvwxyz0123456789'),
(2, 'PT', 'abcdefghijklmnopqrstuvwxyz0123456789');

-- CHECK
SELECT country_id, count(*) 
from keywords_ranks 
where country_id  IN ('AE')
group by country_id;

SELECT *
from keywords_saps
where country_id  IN ('UA')
and sap = 0
and refreshed_at  == toDateTime(0) 