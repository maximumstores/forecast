-- sp_refresh_gold падает на CREATE OR REPLACE VIEW forecast.group_cogs (секция 51_gold_compare):
--   Access Denied: Dataset reorder-497714:mt: Permission bigquery.datasets.update denied
-- group_cogs записано в доступах датасета mt как авторизованное представление; пересоздание такого
-- представления требует права на обновление mt, а у streamlit-planner его нет.
-- Падает каждую ночь с 27.11 (последнее успешное создание представления — 25.11).
-- Текст представления с 25.11 не менялся, поэтому процедура его больше не пересоздаёт:
-- CREATE OR REPLACE VIEW -> CREATE VIEW IF NOT EXISTS. Если тело понадобится изменить —
-- это делает владелец mt вручную.
-- Применять не в 06:30–07:00 Киев. Идемпотентно: повторный запуск ничего не меняет.
-- Откат: sql/migrations/rollback_group_cogs_create_if_not_exists.sql
-- Если применяют вместе с materialize_oos_monthly.sql, откаты выполнять в обратном порядке.

CREATE OR REPLACE TABLE `reorder-497714.forecast.sp_refresh_gold_ddl_backup_1214` AS
SELECT CURRENT_TIMESTAMP() AS saved_at, ddl
FROM `reorder-497714.forecast.INFORMATION_SCHEMA.ROUTINES` WHERE routine_name = 'sp_refresh_gold';

BEGIN
  DECLARE d STRING;
  DECLARE p INT64;
  DECLARE old_s STRING DEFAULT 'CREATE OR REPLACE VIEW `reorder-497714.forecast.group_cogs`';
  DECLARE new_s STRING DEFAULT 'CREATE VIEW IF NOT EXISTS `reorder-497714.forecast.group_cogs`';
  SET d = (SELECT ddl FROM `reorder-497714.forecast.sp_refresh_gold_ddl_backup_1214`);
  SET p = STRPOS(d, '\nBEGIN\n');
  IF p = 0 THEN RAISE USING MESSAGE = 'sp_refresh_gold: не нашёл BEGIN, процедура не изменена'; END IF;
  IF STRPOS(d, new_s) > 0 THEN
    SELECT 'уже применено, процедура не менялась' AS result;
  ELSE
    IF (LENGTH(d) - LENGTH(REPLACE(d, old_s, ''))) != LENGTH(old_s) THEN
      RAISE USING MESSAGE = 'sp_refresh_gold: ожидал ровно одно CREATE OR REPLACE VIEW group_cogs, процедура не изменена';
    END IF;
    SET d = CONCAT(
      REPLACE(SUBSTR(d, 1, p + 6), 'CREATE PROCEDURE', 'CREATE OR REPLACE PROCEDURE'),
      REPLACE(SUBSTR(d, p + 7), old_s, new_s));
    EXECUTE IMMEDIATE d;
  END IF;
END;
