-- Откат: процедура sp_refresh_gold такой, какой была до group_cogs_create_if_not_exists.sql.
-- Внимание: вернётся и ошибка Access Denied на group_cogs, пока у streamlit-planner нет прав на mt.
BEGIN
  EXECUTE IMMEDIATE (
    SELECT REPLACE(ddl, 'CREATE PROCEDURE', 'CREATE OR REPLACE PROCEDURE')
    FROM `reorder-497714.forecast.sp_refresh_gold_ddl_backup_1214`);
END;
