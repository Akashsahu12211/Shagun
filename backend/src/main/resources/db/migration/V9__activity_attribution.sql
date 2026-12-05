-- Older records cannot be safely attributed from a display name alone.
ALTER TABLE activities ADD COLUMN actor_user_id BIGINT NULL,
  ADD INDEX idx_activities_actor (actor_user_id),
  ADD CONSTRAINT fk_activities_actor FOREIGN KEY (actor_user_id) REFERENCES users(id) ON DELETE SET NULL;
ALTER TABLE notifications ADD COLUMN actor_user_id BIGINT NULL,
  ADD INDEX idx_notifications_actor (actor_user_id),
  ADD CONSTRAINT fk_notifications_actor FOREIGN KEY (actor_user_id) REFERENCES users(id) ON DELETE SET NULL;
