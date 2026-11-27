-- Shagun schema v1. All tables are InnoDB / utf8mb4.

CREATE TABLE users (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  mobile      VARCHAR(16)  NOT NULL,
  name        VARCHAR(100) NULL,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_users_mobile (mobile)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE otp_tokens (
  id          BIGINT      NOT NULL AUTO_INCREMENT,
  mobile      VARCHAR(16) NOT NULL,
  code_hash   CHAR(64)    NOT NULL,
  attempts    INT         NOT NULL DEFAULT 0,
  consumed    TINYINT(1)  NOT NULL DEFAULT 0,
  expires_at  DATETIME(6) NOT NULL,
  created_at  DATETIME(6) NOT NULL,
  updated_at  DATETIME(6) NOT NULL,
  PRIMARY KEY (id),
  KEY idx_otp_mobile_created (mobile, created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE refresh_tokens (
  id          BIGINT      NOT NULL AUTO_INCREMENT,
  user_id     BIGINT      NOT NULL,
  token_hash  CHAR(64)    NOT NULL,
  expires_at  DATETIME(6) NOT NULL,
  revoked     TINYINT(1)  NOT NULL DEFAULT 0,
  created_at  DATETIME(6) NOT NULL,
  updated_at  DATETIME(6) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_refresh_token_hash (token_hash),
  KEY idx_refresh_user (user_id),
  CONSTRAINT fk_refresh_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE events (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  host_id     BIGINT       NOT NULL,
  code        VARCHAR(40)  NOT NULL,
  title       VARCHAR(150) NOT NULL,
  occasion    VARCHAR(20)  NOT NULL,
  event_date  DATE         NOT NULL,
  city        VARCHAR(80)  NOT NULL,
  message     VARCHAR(200) NULL,
  visibility  VARCHAR(20)  NOT NULL,
  status      VARCHAR(12)  NOT NULL,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_events_code (code),
  KEY idx_events_host (host_id),
  CONSTRAINT fk_events_host FOREIGN KEY (host_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE gifts (
  id                   BIGINT        NOT NULL AUTO_INCREMENT,
  event_id             BIGINT        NOT NULL,
  title                VARCHAR(150)  NOT NULL,
  category             VARCHAR(20)   NOT NULL,
  priority             VARCHAR(10)   NOT NULL,
  price_inr            BIGINT        NOT NULL,
  quantity             INT           NOT NULL DEFAULT 1,
  store_name           VARCHAR(60)   NULL,
  product_url          VARCHAR(1000) NULL,
  image_url            VARCHAR(1000) NULL,
  emoji                VARCHAR(16)   NULL,
  host_note            VARCHAR(300)  NULL,
  allow_contributions  TINYINT(1)    NOT NULL DEFAULT 1,
  created_at           DATETIME(6)   NOT NULL,
  updated_at           DATETIME(6)   NOT NULL,
  PRIMARY KEY (id),
  KEY idx_gifts_event (event_id),
  CONSTRAINT fk_gifts_event FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE reservations (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  gift_id     BIGINT       NOT NULL,
  user_id     BIGINT       NOT NULL,
  message     VARCHAR(300) NULL,
  status      VARCHAR(12)  NOT NULL,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id),
  KEY idx_res_gift_status (gift_id, status),
  KEY idx_res_user_status (user_id, status),
  CONSTRAINT fk_res_gift FOREIGN KEY (gift_id) REFERENCES gifts (id) ON DELETE CASCADE,
  CONSTRAINT fk_res_user FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE contributions (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  gift_id     BIGINT       NOT NULL,
  user_id     BIGINT       NOT NULL,
  amount_inr  BIGINT       NOT NULL,
  message     VARCHAR(300) NULL,
  status      VARCHAR(12)  NOT NULL,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id),
  KEY idx_con_gift_status (gift_id, status),
  KEY idx_con_user_status (user_id, status),
  CONSTRAINT fk_con_gift FOREIGN KEY (gift_id) REFERENCES gifts (id) ON DELETE CASCADE,
  CONSTRAINT fk_con_user FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE activities (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  event_id    BIGINT       NOT NULL,
  actor_name  VARCHAR(100) NOT NULL,
  type        VARCHAR(24)  NOT NULL,
  gift_title  VARCHAR(150) NOT NULL,
  amount_inr  BIGINT       NULL,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id),
  KEY idx_act_event_created (event_id, created_at),
  CONSTRAINT fk_act_event FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE event_visits (
  id          BIGINT      NOT NULL AUTO_INCREMENT,
  event_id    BIGINT      NOT NULL,
  user_id     BIGINT      NOT NULL,
  created_at  DATETIME(6) NOT NULL,
  updated_at  DATETIME(6) NOT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_visit_event_user (event_id, user_id),
  CONSTRAINT fk_visit_event FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE,
  CONSTRAINT fk_visit_user FOREIGN KEY (user_id) REFERENCES users (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE catalog_items (
  id          BIGINT       NOT NULL AUTO_INCREMENT,
  title       VARCHAR(150) NOT NULL,
  category    VARCHAR(20)  NOT NULL,
  price_inr   BIGINT       NOT NULL,
  emoji       VARCHAR(16)  NOT NULL,
  sort_order  INT          NOT NULL DEFAULT 0,
  created_at  DATETIME(6)  NOT NULL,
  updated_at  DATETIME(6)  NOT NULL,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
