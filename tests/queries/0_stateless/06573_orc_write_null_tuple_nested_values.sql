-- Tags: no-fasttest
-- no-fasttest: requires the ORC input/output format, which is not built in fasttest.

-- The `Array`, `Map` and `Variant` values inside a NULL tuple must not be written to the file:
-- they shifted the values of all the next rows.

SET engine_file_truncate_on_insert = 1;
-- Keeps the values inside the NULL tuples.
SET short_circuit_function_evaluation = 'disable';

INSERT INTO FUNCTION file(currentDatabase() || '_06573.orc', ORC)
SELECT
    number AS id,
    if(number IN (0, 2), NULL, (number, [number, number + 1])) AS arr,
    if(number IN (1, 2), NULL, (number, map('k' || toString(number), number))) AS m,
    if(number IN (1, 2), NULL, (number, if(number % 2, toString(number)::Variant(UInt64, String), number::Variant(UInt64, String)))) AS var,
    if(number = 1, NULL, (number, (number, [(number, [number])]))) AS nested
FROM numbers(6);

SELECT * FROM file(currentDatabase() || '_06573.orc', ORC) ORDER BY id FORMAT Vertical;

-- Several row groups.
INSERT INTO FUNCTION file(currentDatabase() || '_06573_large.orc', ORC)
SELECT if(number % 7 = 3, NULL, (number, range(number % 5), if(number % 3 = 0, toString(number)::Variant(UInt64, String), number::Variant(UInt64, String)))) AS x
FROM numbers(25000);

SELECT count(), countIf(x.2 != range(assumeNotNull(x.1) % 5)), countIf(toString(x.3) != toString(x.1))
FROM file(currentDatabase() || '_06573_large.orc', ORC)
WHERE x IS NOT NULL;
