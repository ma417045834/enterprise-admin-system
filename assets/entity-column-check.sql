-- PostgreSQL 16，只读核对实体映射。用独立连接、能看到目标表全部列的只读账号。
-- 在同一事务内从实体元数据提供完整清单。不要从待核查的库反推期望。
-- BEGIN READ ONLY;
-- SET LOCAL qa.expected_columns = '[
--   {"table_schema":"public","table_name":"orders","column_name":"id","data_type":"bigint","nullable":false},
--   {"table_schema":"public","table_name":"orders","column_name":"code","data_type":"character varying","max_length":24},
--   {"table_schema":"public","table_name":"orders","column_name":"amount","data_type":"numeric","numeric_precision":12,"numeric_scale":2}
-- ]';
-- 在此执行本文件，最后 ROLLBACK。程序也可用参数化 SELECT set_config('qa.expected_columns', $1, true)。
-- table_schema、table_name、column_name 和 data_type 必填，使用 information_schema.columns 原名。
-- 提供原始 JSON 数组，重复键、缺失必填项或类型不符会报告 invalid_contract。
-- 可选属性省略或 null 时跳过。nullable 用 JSON 布尔值，其余用整数值，8.0 与 8 等价。
-- PG16 的 max_length 为 1..10485760，numeric_precision 为 1..1000，
-- numeric_scale 为 -1000..1000，可以为负数、零或超过精度。
-- 其他数据库需适配对应元数据和类型语义。
-- max_length 只核对 character / character varying，精度与小数位只核对 numeric。
-- 仅覆盖清单涉及的表。数组、域、自定义类型须另验。未检查默认值、索引、时间精度或 CHECK 等约束。
-- 只有成功执行且无差异行才表示所选属性匹配。额外列需人工复核，无权查看可能表现为缺列。

WITH raw AS (
    SELECT coalesce(nullif(current_setting('qa.expected_columns', true), ''), '[]') AS doc
), manifest AS (
    -- 先在原文上识别重复键，避免 jsonb 自动保留最后一个值。非法输入用空对象触发 invalid_contract。
    SELECT CASE WHEN jsonb_typeof(item) = 'object' THEN item ELSE '{}'::jsonb END AS item
    FROM raw CROSS JOIN LATERAL jsonb_array_elements(
        CASE WHEN doc IS JSON ARRAY WITH UNIQUE KEYS THEN doc::jsonb ELSE '[{}]'::jsonb END
    ) AS t(item)
), expected AS (
    SELECT e.*, m.item, count(*) OVER (PARTITION BY table_schema, table_name, column_name) AS copies,
           EXISTS (
               SELECT FROM (VALUES (e.max_length, 1, 10485760),
                                   (e.numeric_precision, 1, 1000),
                                   (e.numeric_scale, -1000, 1000)) AS attr(val, lo, hi)
               WHERE CASE WHEN val IS NULL THEN false
                          WHEN jsonb_typeof(val) <> 'number' THEN true
                          ELSE val::numeric NOT BETWEEN lo AND hi OR val::numeric <> trunc(val::numeric)
                     END
           ) AS invalid_dimension
    FROM manifest m
    CROSS JOIN LATERAL jsonb_to_record(m.item) AS e(
        table_schema text, table_name text, column_name text, data_type text,
        max_length jsonb, numeric_precision jsonb, numeric_scale jsonb, nullable jsonb
    )
), actual AS (
    SELECT c.table_schema::text, c.table_name::text, c.column_name::text, c.data_type, c.domain_name,
           c.character_maximum_length AS max_length, c.numeric_precision,
           -- PG16 信息模式可能返回负 scale 的低 11 位（如 -1 返回 2047）。
           CASE WHEN c.data_type = 'numeric' AND c.numeric_scale BETWEEN 1048 AND 2047
                THEN c.numeric_scale - 2048 ELSE c.numeric_scale END AS numeric_scale,
           c.is_nullable = 'YES' AS nullable
    FROM information_schema.columns c
    JOIN (SELECT DISTINCT table_schema, table_name FROM expected) t USING (table_schema, table_name)
), compared AS (
    SELECT table_schema, table_name, column_name, e.item AS wanted, to_jsonb(a) AS found,
        CASE
            WHEN e.item IS NULL THEN ARRAY['not_mapped_in_code']
            WHEN nullif(btrim(e.table_schema), '') IS NULL OR nullif(btrim(e.table_name), '') IS NULL
              OR nullif(btrim(e.column_name), '') IS NULL OR nullif(btrim(e.data_type), '') IS NULL
              OR jsonb_typeof(e.item->'table_schema') <> 'string' OR jsonb_typeof(e.item->'table_name') <> 'string'
              OR jsonb_typeof(e.item->'column_name') <> 'string' OR jsonb_typeof(e.item->'data_type') <> 'string'
              OR jsonb_typeof(e.nullable) <> 'boolean' OR e.invalid_dimension
              OR e.item - ARRAY['table_schema','table_name','column_name','data_type','max_length',
                                'numeric_precision','numeric_scale','nullable'] <> '{}'::jsonb
              OR (e.max_length IS NOT NULL AND e.data_type NOT IN ('character', 'character varying'))
              OR ((e.numeric_precision IS NOT NULL OR e.numeric_scale IS NOT NULL) AND e.data_type <> 'numeric')
              THEN ARRAY['invalid_contract']
            WHEN e.copies > 1 THEN ARRAY['duplicate_contract']
            WHEN a.column_name IS NULL THEN ARRAY['missing_in_db']
            WHEN a.domain_name IS NOT NULL OR a.data_type IN ('USER-DEFINED','ARRAY') THEN ARRAY['unsupported_type']
            ELSE array_remove(ARRAY[
                CASE WHEN e.data_type <> a.data_type THEN 'data_type' END,
                CASE WHEN e.max_length IS NOT NULL AND e.max_length IS DISTINCT FROM to_jsonb(a.max_length) THEN 'max_length' END,
                CASE WHEN e.numeric_precision IS NOT NULL AND e.numeric_precision IS DISTINCT FROM to_jsonb(a.numeric_precision)
                     THEN 'numeric_precision' END,
                CASE WHEN e.numeric_scale IS NOT NULL AND e.numeric_scale IS DISTINCT FROM to_jsonb(a.numeric_scale)
                     THEN 'numeric_scale' END,
                CASE WHEN e.nullable IS NOT NULL AND e.nullable <> to_jsonb(a.nullable) THEN 'nullable' END
            ], NULL)
        END AS issues
    FROM expected e FULL JOIN actual a USING (table_schema, table_name, column_name)
)
SELECT table_schema, table_name, column_name, issues, wanted, found
FROM compared WHERE cardinality(issues) > 0
UNION ALL
SELECT NULL, NULL, NULL, ARRAY['empty_contract'], NULL, NULL WHERE NOT EXISTS (SELECT FROM expected)
ORDER BY table_schema, table_name, column_name;
