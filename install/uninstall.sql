-- ════════════════════════════════════════════════════════════════════
--  STATE DEPARTMENT — UNINSTALL / reverse the SQL install
--  (Note: this does NOT affect your mouse — that was an NUI focus issue,
--   not a database one. Run only if you want the resource gone.)
-- ════════════════════════════════════════════════════════════════════

DELETE FROM `job_grades`        WHERE `job_name` = 'statedept';
DELETE FROM `jobs`              WHERE `name` = 'statedept';

DELETE FROM `addon_account`     WHERE `name` = 'society_statedept';
DELETE FROM `addon_account_data`WHERE `account_name` = 'society_statedept';
DELETE FROM `datastore`         WHERE `name` = 'society_statedept';
DELETE FROM `datastore_data`    WHERE `name` = 'society_statedept';

-- This drops every issued passport record. Remove this line if you want
-- to keep the registry table.
DROP TABLE IF EXISTS `state_passports`;
