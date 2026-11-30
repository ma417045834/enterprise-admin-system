-- 实体字段与真实库列名核对（Gate 2）
--
-- 用法：
--   1. 从代码里导出「表名, 列名」清单（ORM 元数据、实体注解扫描、或测试里反射生成），
--      写成下面 expected 的 VALUES 列表；
--   2. 在真实目标数据库上执行，结果为空即零差异。
--   第一段找「代码里有、库里没有」的列（拼写错误、漏建、迁移未执行）；
--   第二段找「库里有、代码里没有」的列（废弃列或漏映射，按需忽略审计列）。

-- ===================== PostgreSQL =====================
WITH expected(table_name, column_name) AS (
    VALUES
        ('biz_order', 'order_no'),
        ('biz_order', 'ordre_date')  -- 故意拼错的示例：会被报为 missing_in_db
        -- ... 由脚本生成
),
actual AS (
    SELECT table_name, column_name
    FROM information_schema.columns
    WHERE table_schema = current_schema()
)
SELECT 'missing_in_db' AS issue, e.table_name, e.column_name
FROM expected e
LEFT JOIN actual a USING (table_name, column_name)
WHERE a.column_name IS NULL
UNION ALL
SELECT 'not_mapped_in_code' AS issue, a.table_name, a.column_name
FROM actual a
WHERE a.table_name IN (SELECT DISTINCT table_name FROM expected)
  AND NOT EXISTS (
      SELECT 1 FROM expected e
      WHERE e.table_name = a.table_name AND e.column_name = a.column_name
  )
ORDER BY issue, table_name, column_name;

-- ===================== MySQL 8 =====================
-- 把 current_schema() 换成 DATABASE()，其余写法相同：
--   WHERE table_schema = DATABASE()

-- ===================== 附：可清空字段的约束检查 =====================
-- 列出所有 CHECK 约束，人工核对「默认 / 未选择」是否允许 NULL、是否误要求空字符串（PostgreSQL）
SELECT conrelid::regclass AS table_name, conname, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE contype = 'c'
  AND connamespace = current_schema()::regnamespace
ORDER BY 1, 2;
