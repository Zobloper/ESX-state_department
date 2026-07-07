-- ════════════════════════════════════════════════════════════════════
--  STATE DEPARTMENT — database install
--  Run this once against your ESX database.
-- ════════════════════════════════════════════════════════════════════

-- 1) Passport registry -------------------------------------------------
CREATE TABLE IF NOT EXISTS `state_passports` (
  `id`              INT NOT NULL AUTO_INCREMENT,
  `passport_number` VARCHAR(20)  NOT NULL,
  `identifier`      VARCHAR(80)  NOT NULL,
  `firstname`       VARCHAR(60)  DEFAULT NULL,
  `lastname`        VARCHAR(60)  DEFAULT NULL,
  `dob`             VARCHAR(20)  DEFAULT NULL,
  `sex`             VARCHAR(2)   DEFAULT NULL,
  `birthplace`      VARCHAR(80)  DEFAULT NULL,
  `issue_date`      DATETIME     DEFAULT CURRENT_TIMESTAMP,
  `expiry_date`     DATETIME     DEFAULT NULL,
  `revoked`         TINYINT(1)   NOT NULL DEFAULT 0,
  PRIMARY KEY (`id`),
  UNIQUE KEY `passport_number` (`passport_number`),
  KEY `identifier` (`identifier`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2) Job + grades ------------------------------------------------------
INSERT INTO `jobs` (`name`, `label`) VALUES
  ('statedept', 'State Department')
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`);

INSERT INTO `job_grades`
  (`job_name`, `grade`, `name`, `label`, `salary`, `skin_male`, `skin_female`) VALUES
  ('statedept', 0, 'clerk',    'Clerk',    250, '{}', '{}'),
  ('statedept', 1, 'agent',    'Agent',    500, '{}', '{}'),
  ('statedept', 2, 'director', 'Director', 900, '{}', '{}')
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`), `salary` = VALUES(`salary`);

-- 3) Society (boss menu money) — esx_society / esx_addonaccount --------
INSERT INTO `addon_account` (`name`, `label`, `shared`) VALUES
  ('society_statedept', 'State Department', 1)
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`);

INSERT INTO `addon_account_data` (`account_name`, `money`, `owner`) VALUES
  ('society_statedept', 0, NULL)
ON DUPLICATE KEY UPDATE `account_name` = VALUES(`account_name`);

INSERT INTO `datastore` (`name`, `label`, `shared`) VALUES
  ('society_statedept', 'State Department', 1)
ON DUPLICATE KEY UPDATE `label` = VALUES(`label`);

INSERT INTO `datastore_data` (`name`, `owner`, `data`) VALUES
  ('society_statedept', NULL, '{}')
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`);

-- NOTE: some esx_society versions also need the society registered in
-- their config/society list. If your boss menu shows no funds, add
-- 'statedept' to esx_society's society registration as well.
