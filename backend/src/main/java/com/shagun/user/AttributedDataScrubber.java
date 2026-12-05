package com.shagun.user;

import com.shagun.common.ApiException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/**
 * Internal building block only: removes a limited set of reliably attributed copies.
 * This is NOT account deletion and must not be exposed as a deletion endpoint. In particular,
 * legacy rows, free text, uploads, hosted content, sessions, logs and backups are not covered.
 * A future orchestrator must serialize concurrent writes and handle all remaining data.
 */
@Service
public class AttributedDataScrubber {
    private final JdbcTemplate jdbc;
    private final UserRepository users;

    public AttributedDataScrubber(JdbcTemplate jdbc, UserRepository users) {
        this.jdbc = jdbc;
        this.users = users;
    }

    /** Joins the caller's transaction so every change rolls back together on failure. */
    @Transactional(propagation = Propagation.MANDATORY)
    public void scrubKnownCopies(long userId) {
        users.findByIdForUpdate(userId).orElseThrow(() -> ApiException.unauthorized("Account not found"));
        jdbc.update("DELETE FROM activities WHERE actor_user_id = ?", userId);
        jdbc.update("DELETE FROM notifications WHERE actor_user_id = ? OR user_id = ?", userId, userId);
        jdbc.update("UPDATE reservations SET message = NULL WHERE user_id = ?", userId);
        jdbc.update("UPDATE contributions SET message = NULL WHERE user_id = ?", userId);
    }
}
