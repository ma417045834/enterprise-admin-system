-- 仅用一次性 PostgreSQL 16 测试库。运行含分类断言的完整命令见 evals/README.md。
-- 所有测试对象随事务回滚。用同一份核对 SQL 逐项注入差异，异常或返回行数不符即失败。
\set ON_ERROR_STOP on
BEGIN;
CREATE SCHEMA skill_eval;
CREATE TABLE skill_eval.orders (d date NOT NULL, code varchar(8), amount numeric(10,2));
CREATE FUNCTION skill_eval.assert_count(got int, wanted int) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
    IF got <> wanted THEN RAISE EXCEPTION '差异行数 %，期望 %', got, wanted; END IF;
END $$;

SET LOCAL qa.expected_columns = '[]';
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
SET LOCAL qa.expected_columns = '[
  {"table_schema":"skill_eval","table_name":"orders","column_name":"d","data_type":"date","nullable":false},
  {"table_schema":"skill_eval","table_name":"orders","column_name":"code","data_type":"character varying","max_length":8},
  {"table_schema":"skill_eval","table_name":"orders","column_name":"amount","data_type":"numeric","numeric_precision":10,"numeric_scale":2}
]';
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 0);

SAVEPOINT matching;
-- 类型错误和重复键即使隐式转换后能匹配，也必须失败。
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"max_length":8', '"max_length":24,"max_length":8'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"max_length":8', '"nullable":"yes"'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"max_length":8', '"nullable":1'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"max_length":8', '"max_length":"8"'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"numeric_precision":10', '"numeric_precision":"10"'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"numeric_scale":2', '"numeric_scale":"2"'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"max_length":8', '"max_length":null,"nullable":null'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 0);
ROLLBACK TO matching;

ALTER TABLE skill_eval.orders ALTER d TYPE integer USING 1;
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders ALTER d DROP NOT NULL;
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders ALTER code TYPE varchar(7);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders ALTER amount TYPE numeric(12,2);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders ALTER amount TYPE numeric(10,3);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders RENAME d TO day;
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 2);
ROLLBACK TO matching;
ALTER TABLE skill_eval.orders ALTER code TYPE varchar;
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO matching;

-- 可选的精度、长度省略时不比较。另一个 schema 的同名表不会混入。
CREATE TEMP TABLE orders (other_id int);
SET LOCAL qa.expected_columns = '[
  {"table_schema":"skill_eval","table_name":"orders","column_name":"d","data_type":"date"},
  {"table_schema":"skill_eval","table_name":"orders","column_name":"code","data_type":"character varying"},
  {"table_schema":"skill_eval","table_name":"orders","column_name":"amount","data_type":"numeric"}
]';
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 0);
SAVEPOINT defaults;
SELECT set_config('qa.expected_columns', replace(current_setting('qa.expected_columns'), '"code",', '"code","max_lenght":8,'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);
ROLLBACK TO defaults;
SELECT set_config('qa.expected_columns', (c || (c -> 0))::text, true)
FROM (SELECT current_setting('qa.expected_columns')::jsonb AS c) src;
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 2);
ROLLBACK TO defaults;
ALTER TABLE skill_eval.orders ALTER code TYPE text[] USING ARRAY[code];
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 1);

-- 合法边界。整数值可带尾零，负 scale 要与还原后的声明匹配，scale 可超过 precision。
CREATE TABLE skill_eval.bounds (
    code varchar(8), wide char(10485760), small char(1), units numeric(1,0),
    rounded numeric(9,-1), minimum numeric(1000,-1000), maximum numeric(1,1000)
);
SET LOCAL qa.expected_columns = '[
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"code","data_type":"character varying","max_length":8.0},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"wide","data_type":"character","max_length":10485760},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"small","data_type":"character","max_length":1},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"units","data_type":"numeric","numeric_precision":1.0,"numeric_scale":0},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"rounded","data_type":"numeric","numeric_precision":9,"numeric_scale":-1.0},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"minimum","data_type":"numeric","numeric_precision":1000,"numeric_scale":-1000},
  {"table_schema":"skill_eval","table_name":"bounds","column_name":"maximum","data_type":"numeric","numeric_precision":1,"numeric_scale":1000}
]';
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 0);
SAVEPOINT bounds;

-- 数值合法但与表不一致，期望三项分别为 max_length、numeric_precision、numeric_scale。
SELECT set_config('qa.expected_columns', replace(replace(replace(current_setting('qa.expected_columns'),
    '"max_length":8.0', '"max_length":7'), '"numeric_precision":1.0', '"numeric_precision":2'),
    '"numeric_scale":-1.0', '"numeric_scale":-2'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 3);
ROLLBACK TO bounds;

-- 以下清单均应报告 invalid_contract。末项刻意采用 PG16 信息模式中 -1 的原始编码。
SELECT set_config('qa.expected_columns', replace(replace(replace(current_setting('qa.expected_columns'),
    '"max_length":8.0', '"max_length":8.5'), '"numeric_precision":1.0', '"numeric_precision":1.1'),
    '"numeric_scale":-1.0', '"numeric_scale":-1.5'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 3);
ROLLBACK TO bounds;
SELECT set_config('qa.expected_columns', replace(replace(replace(current_setting('qa.expected_columns'),
    '"max_length":8.0', '"max_length":0'), '"numeric_precision":1.0', '"numeric_precision":0'),
    '"numeric_scale":-1.0', '"numeric_scale":-1001'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 3);
ROLLBACK TO bounds;
SELECT set_config('qa.expected_columns', replace(replace(replace(current_setting('qa.expected_columns'),
    '"max_length":8.0', '"max_length":-1'), '"numeric_precision":1.0', '"numeric_precision":-1'),
    '"numeric_scale":-1.0', '"numeric_scale":1001'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 3);
ROLLBACK TO bounds;
SELECT set_config('qa.expected_columns', replace(replace(replace(current_setting('qa.expected_columns'),
    '"max_length":8.0', '"max_length":10485761'), '"numeric_precision":1.0', '"numeric_precision":1001'),
    '"numeric_scale":-1.0', '"numeric_scale":2047'), true);
\ir ../assets/entity-column-check.sql
SELECT skill_eval.assert_count(:ROW_COUNT, 3);
ROLLBACK;
\echo skill_eval_complete
