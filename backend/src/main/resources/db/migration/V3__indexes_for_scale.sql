-- Hot paths: "my registries" (visits by user, newest first), host event list, auth table cleanup jobs.
CREATE INDEX idx_visit_user_updated ON event_visits (user_id, updated_at);
CREATE INDEX idx_events_host_created ON events (host_id, created_at);
CREATE INDEX idx_refresh_expires ON refresh_tokens (expires_at);
CREATE INDEX idx_otp_expires ON otp_tokens (expires_at);
CREATE INDEX idx_con_user_status_created ON contributions (user_id, status, created_at);
CREATE INDEX idx_res_user_status_created ON reservations (user_id, status, created_at);
