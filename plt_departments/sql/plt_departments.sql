-- ============================================================
--  plt_departments – Script SQL de création des tables
--  Compatible MySQL / MariaDB
-- ============================================================

-- Départements (nœuds + liens du graphe)
CREATE TABLE IF NOT EXISTS `plt_departments` (
    `id`         VARCHAR(64)  NOT NULL,
    `label`      VARCHAR(128) NOT NULL DEFAULT '',
    `data`       LONGTEXT     NOT NULL DEFAULT '{}',
    `created_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Membres des départements
CREATE TABLE IF NOT EXISTS `plt_dept_members` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `citizenid`   VARCHAR(64)  NOT NULL,
    `job`         VARCHAR(64)  NOT NULL,
    `grade`       INT          NOT NULL DEFAULT 0,
    `division_id` INT          DEFAULT NULL,
    `joined_at`   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_member` (`citizenid`, `job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Rangs des départements
CREATE TABLE IF NOT EXISTS `plt_dept_ranks` (
    `id`     INT          NOT NULL AUTO_INCREMENT,
    `job`    VARCHAR(64)  NOT NULL,
    `grade`  INT          NOT NULL DEFAULT 0,
    `name`   VARCHAR(128) NOT NULL DEFAULT '',
    `salary` INT          NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_rank` (`job`, `grade`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Finances des départements
CREATE TABLE IF NOT EXISTS `plt_dept_finances` (
    `id`      INT         NOT NULL AUTO_INCREMENT,
    `job`     VARCHAR(64) NOT NULL,
    `balance` BIGINT      NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_job` (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Transactions financières
CREATE TABLE IF NOT EXISTS `plt_dept_transactions` (
    `id`         INT          NOT NULL AUTO_INCREMENT,
    `job`        VARCHAR(64)  NOT NULL,
    `type`       VARCHAR(32)  NOT NULL DEFAULT 'deposit',
    `amount`     BIGINT       NOT NULL DEFAULT 0,
    `author_cid` VARCHAR(64)  DEFAULT NULL,
    `reason`     VARCHAR(255) DEFAULT NULL,
    `created_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Paramètres des départements (auto-pay, etc.)
CREATE TABLE IF NOT EXISTS `plt_dept_settings` (
    `id`       INT         NOT NULL AUTO_INCREMENT,
    `job`      VARCHAR(64) NOT NULL,
    `auto_pay` VARCHAR(32) DEFAULT NULL,
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_job` (`job`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Divisions
CREATE TABLE IF NOT EXISTS `plt_dept_divisions` (
    `id`         INT          NOT NULL AUTO_INCREMENT,
    `job`        VARCHAR(64)  NOT NULL,
    `name`       VARCHAR(128) NOT NULL DEFAULT '',
    `created_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Rapports officiers
CREATE TABLE IF NOT EXISTS `plt_dept_reports` (
    `id`         INT          NOT NULL AUTO_INCREMENT,
    `job`        VARCHAR(64)  NOT NULL,
    `author_cid` VARCHAR(64)  NOT NULL,
    `target_cid` VARCHAR(64)  NOT NULL,
    `content`    TEXT         NOT NULL,
    `created_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Mails des départements
CREATE TABLE IF NOT EXISTS `plt_dept_mails` (
    `id`      INT          NOT NULL AUTO_INCREMENT,
    `job`     VARCHAR(64)  NOT NULL,
    `subject` VARCHAR(255) NOT NULL DEFAULT '',
    `body`    TEXT         NOT NULL,
    `sent_at` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tenues / uniformes par rang
CREATE TABLE IF NOT EXISTS `plt_dept_outfits` (
    `id`     INT         NOT NULL AUTO_INCREMENT,
    `job`    VARCHAR(64) NOT NULL,
    `grade`  INT         NOT NULL DEFAULT 0,
    `outfit` LONGTEXT    NOT NULL DEFAULT '{}',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uq_outfit` (`job`, `grade`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Fourrière
CREATE TABLE IF NOT EXISTS `plt_impound` (
    `id`         INT          NOT NULL AUTO_INCREMENT,
    `plate`      VARCHAR(16)  NOT NULL,
    `reason`     VARCHAR(255) DEFAULT NULL,
    `officer_id` VARCHAR(64)  DEFAULT NULL,
    `fine`       INT          NOT NULL DEFAULT 0,
    `seized_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `released`   TINYINT(1)   NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Radars de vitesse
CREATE TABLE IF NOT EXISTS `plt_radars` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `coords`      TEXT         NOT NULL,
    `heading`     FLOAT        NOT NULL DEFAULT 0.0,
    `speed_limit` INT          NOT NULL DEFAULT 80,
    `dept_id`     VARCHAR(64)  DEFAULT NULL,
    `name`        VARCHAR(128) NOT NULL DEFAULT 'Mobile Radar',
    `active`      TINYINT(1)   NOT NULL DEFAULT 1,
    `created_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Preuves (douilles, etc.)
CREATE TABLE IF NOT EXISTS `plt_evidence` (
    `id`            INT         NOT NULL AUTO_INCREMENT,
    `coords`        TEXT        NOT NULL,
    `weapon_hash`   BIGINT      DEFAULT NULL,
    `evidence_type` VARCHAR(32) NOT NULL DEFAULT 'casing',
    `collected`     TINYINT(1)  NOT NULL DEFAULT 0,
    `created_at`    TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- BOLOs (Be On the Look Out)
CREATE TABLE IF NOT EXISTS `plt_bolos` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `type`        VARCHAR(32)  NOT NULL DEFAULT 'vehicle',
    `title`       VARCHAR(255) NOT NULL DEFAULT '',
    `description` TEXT         DEFAULT NULL,
    `plate`       VARCHAR(16)  DEFAULT NULL,
    `owner`       VARCHAR(128) DEFAULT NULL,
    `last_seen`   VARCHAR(255) DEFAULT NULL,
    `issued_by`   VARCHAR(128) DEFAULT NULL,
    `issued_date` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `archived`    TINYINT(1)   NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Mandats d'arrêt
CREATE TABLE IF NOT EXISTS `plt_warrants` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `subject`     VARCHAR(255) NOT NULL DEFAULT '',
    `charges`     TEXT         DEFAULT NULL,
    `description` TEXT         DEFAULT NULL,
    `issued_by`   VARCHAR(128) DEFAULT NULL,
    `issued_date` TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    `completed`   TINYINT(1)   NOT NULL DEFAULT 0,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Journaux de service (duty logs)
CREATE TABLE IF NOT EXISTS `plt_duty_logs` (
    `id`         INT         NOT NULL AUTO_INCREMENT,
    `citizenid`  VARCHAR(64) NOT NULL,
    `job`        VARCHAR(64) NOT NULL,
    `action`     VARCHAR(16) NOT NULL DEFAULT 'on',
    `logged_at`  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Dossiers (case files)
CREATE TABLE IF NOT EXISTS `plt_case_files` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `job`         VARCHAR(64)  NOT NULL,
    `title`       VARCHAR(255) NOT NULL DEFAULT '',
    `description` TEXT         DEFAULT NULL,
    `author_cid`  VARCHAR(64)  NOT NULL,
    `status`      VARCHAR(32)  NOT NULL DEFAULT 'open',
    `created_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Distinctions / honneurs
CREATE TABLE IF NOT EXISTS `plt_dept_honors` (
    `id`          INT          NOT NULL AUTO_INCREMENT,
    `citizenid`   VARCHAR(64)  NOT NULL,
    `job`         VARCHAR(64)  NOT NULL,
    `title`       VARCHAR(255) NOT NULL DEFAULT '',
    `description` TEXT         DEFAULT NULL,
    `given_by`    VARCHAR(64)  DEFAULT NULL,
    `given_at`    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- News / Articles
CREATE TABLE IF NOT EXISTS `plt_dept_news` (
    `id`         INT          NOT NULL AUTO_INCREMENT,
    `job`        VARCHAR(64)  NOT NULL,
    `title`      VARCHAR(255) NOT NULL DEFAULT '',
    `content`    TEXT         NOT NULL,
    `author_cid` VARCHAR(64)  DEFAULT NULL,
    `posted_at`  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Mails (mise à jour : ajout sender_cid et is_read)
ALTER TABLE `plt_dept_mails`
    ADD COLUMN IF NOT EXISTS `sender_cid` VARCHAR(64) DEFAULT NULL,
    ADD COLUMN IF NOT EXISTS `is_read`    TINYINT(1)  NOT NULL DEFAULT 0;
