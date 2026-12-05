ALTER TABLE users MODIFY mobile VARCHAR(16) NULL;
ALTER TABLE users ADD COLUMN deleted BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE pending_file_deletions (
  filename VARCHAR(36) NOT NULL PRIMARY KEY,
  created_at DATETIME(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Short-lived rows coordinate OTP verification and account deletion across instances.
CREATE TABLE auth_phone_locks (
  lock_key CHAR(64) NOT NULL PRIMARY KEY
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
