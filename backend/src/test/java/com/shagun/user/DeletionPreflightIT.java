package com.shagun.user;

import static org.junit.jupiter.api.Assertions.*;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.annotation.Transactional;

@SpringBootTest
@Transactional
class DeletionPreflightIT {
    @Autowired JdbcTemplate jdbc;
    @Autowired DeletionPreflight preflight;

    @DynamicPropertySource
    static void requireDedicatedDatabase(DynamicPropertyRegistry registry) {
        String db = System.getenv("DB_URL");
        if (db == null || !db.matches("jdbc:mysql://[^/]+/shagun_cleanup_it(?:\\?.*)?"))
            throw new IllegalStateException("Set DB_URL to a dedicated shagun_cleanup_it database");
    }

    @Test void countsOwnedAndAttributedDataWithoutGuessingLegacyNames() {
        String mobile = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        String code = "preflight-" + UUID.randomUUID().toString().substring(0, 12);
        jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Shared Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", mobile);
        long user = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, mobile);
        jdbc.update("INSERT INTO events(host_id, code, title, occasion, event_date, city, visibility, status, created_at, updated_at) VALUES (?, ?, 'Test', 'WEDDING', '2027-01-01', 'Delhi', 'PUBLIC', 'LIVE', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", user, code);
        long event = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
        DeletionPreflight.Inventory before = preflight.inspect(user);
        jdbc.update("INSERT INTO activities(event_id, actor_user_id, actor_name, type, gift_title, created_at, updated_at) VALUES (?, ?, 'Shared Name', 'RESERVED', 'Gift', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event, user);
        jdbc.update("INSERT INTO activities(event_id, actor_user_id, actor_name, type, gift_title, created_at, updated_at) VALUES (?, NULL, 'Shared Name', 'RESERVED', 'Gift', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event);
        jdbc.update("INSERT INTO notifications(user_id, actor_user_id, event_id, message, is_read, created_at, updated_at) VALUES (?, ?, ?, 'Test', FALSE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", user, user, event);
        jdbc.update("INSERT INTO notifications(user_id, actor_user_id, event_id, message, is_read, created_at, updated_at) VALUES (?, NULL, ?, 'Test', FALSE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", user, event);
        DeletionPreflight.Inventory after = preflight.inspect(user);
        assertEquals(1, after.hostedEvents());
        assertEquals(1, after.authoredActivities());
        assertEquals(1, after.authoredNotifications());
        assertEquals(2, after.receivedNotifications());
        assertEquals(before.legacyActivities() + 1, after.legacyActivities());
        assertEquals(before.legacyNotifications() + 1, after.legacyNotifications());
        assertTrue(after.hasUnattributedLegacy());
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM activities WHERE event_id=?", Integer.class, event));
        assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM notifications WHERE event_id=?", Integer.class, event));
    }
}
