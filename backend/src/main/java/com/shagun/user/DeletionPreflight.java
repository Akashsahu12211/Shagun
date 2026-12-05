package com.shagun.user;

import com.shagun.common.ApiException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Read-only partial inventory for the future deletion flow. It does not modify data and is not
 * proof of erasure: free text, logs, caches, backups and other stores are not covered here.
 */
@Service
public class DeletionPreflight {
    private final JdbcTemplate jdbc;
    private final UserRepository users;

    public DeletionPreflight(JdbcTemplate jdbc, UserRepository users) {
        this.jdbc = jdbc;
        this.users = users;
    }

    public record Inventory(long hostedEvents, long reservations, long pledges, long uploads,
                            long authoredActivities, long authoredNotifications, long receivedNotifications,
                            long legacyActivities, long legacyNotifications) {
        /** Unattributed historical rows cannot safely be assigned to one person by name. */
        public boolean hasUnattributedLegacy() { return legacyActivities > 0 || legacyNotifications > 0; }
    }

    @Transactional(readOnly = true)
    public Inventory inspect(long userId) {
        if (!users.existsById(userId)) throw ApiException.unauthorized("Account not found");
        return new Inventory(
                count("SELECT COUNT(*) FROM events WHERE host_id = ?", userId),
                count("SELECT COUNT(*) FROM reservations WHERE user_id = ?", userId),
                count("SELECT COUNT(*) FROM contributions WHERE user_id = ?", userId),
                count("SELECT COUNT(*) FROM uploads WHERE user_id = ?", userId),
                count("SELECT COUNT(*) FROM activities WHERE actor_user_id = ?", userId),
                count("SELECT COUNT(*) FROM notifications WHERE actor_user_id = ?", userId),
                count("SELECT COUNT(*) FROM notifications WHERE user_id = ?", userId),
                count("SELECT COUNT(*) FROM activities WHERE actor_user_id IS NULL"),
                count("SELECT COUNT(*) FROM notifications WHERE actor_user_id IS NULL"));
    }

    private long count(String sql, Object... args) {
        Long value = jdbc.queryForObject(sql, Long.class, args);
        return value == null ? 0 : value;
    }
}
