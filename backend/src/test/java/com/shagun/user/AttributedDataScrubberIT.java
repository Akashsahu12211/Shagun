package com.shagun.user;

import static org.junit.jupiter.api.Assertions.*;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.IllegalTransactionStateException;
import org.springframework.transaction.support.TransactionTemplate;

@SpringBootTest
class AttributedDataScrubberIT {
    @Autowired JdbcTemplate jdbc;
    @Autowired AttributedDataScrubber scrubber;
    @Autowired TransactionTemplate transactions;

    @DynamicPropertySource
    static void requireDedicatedDatabase(DynamicPropertyRegistry registry) {
        String db = System.getenv("DB_URL");
        if (db == null || !db.matches("jdbc:mysql://[^/]+/shagun_cleanup_it(?:\\?.*)?"))
            throw new IllegalStateException("Set DB_URL to a dedicated shagun_cleanup_it database");
    }

    @Test void needsTransaction() {
        assertThrows(IllegalTransactionStateException.class, () -> scrubber.scrubKnownCopies(1));
    }

    @Test void targetsOnlyTheSpecifiedActorAndRollsBackAsAUnit() {
        String suffix = UUID.randomUUID().toString().substring(0, 12);
        String mobileA = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        String mobileB = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        Long userA = null, userB = null, event = null;
        try {
            jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Same Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", mobileA);
            userA = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, mobileA);
            jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Same Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", mobileB);
            userB = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, mobileB);
            String code = "scrub-" + suffix;
            jdbc.update("INSERT INTO events(host_id, code, title, occasion, event_date, city, visibility, status, created_at, updated_at) VALUES (?, ?, 'Test', 'WEDDING', '2027-01-01', 'Delhi', 'PUBLIC', 'LIVE', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", userB, code);
            event = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
            jdbc.update("INSERT INTO gifts(event_id, title, category, priority, price_inr, quantity, created_at, updated_at) VALUES (?, 'Test gift', 'OTHER', 'HIGH', 1000, 2, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event);
            long gift = jdbc.queryForObject("SELECT id FROM gifts WHERE event_id=?", Long.class, event);
            jdbc.update("INSERT INTO gifts(event_id, title, category, priority, price_inr, quantity, created_at, updated_at) VALUES (?, 'Group gift', 'OTHER', 'HIGH', 1000, 1, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event);
            long groupGift = jdbc.queryForObject("SELECT id FROM gifts WHERE event_id=? AND title='Group gift'", Long.class, event);
            for (long user : new long[]{userA, userB}) {
                jdbc.update("INSERT INTO reservations(gift_id, user_id, message, status, created_at, updated_at) VALUES (?, ?, ?, 'ACTIVE', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", gift, user, "private-" + user);
                jdbc.update("INSERT INTO contributions(gift_id, user_id, amount_inr, message, status, created_at, updated_at) VALUES (?, ?, 100, ?, 'ACTIVE', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", groupGift, user, "pledge-" + user);
                jdbc.update("INSERT INTO activities(event_id, actor_user_id, actor_name, type, gift_title, created_at, updated_at) VALUES (?, ?, 'Same Name', 'RESERVED', 'Test gift', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event, user);
                jdbc.update("INSERT INTO notifications(user_id, actor_user_id, event_id, message, is_read, created_at, updated_at) VALUES (?, ?, ?, 'notice', FALSE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", userB, user, event);
            }
            jdbc.update("INSERT INTO activities(event_id, actor_user_id, actor_name, type, gift_title, created_at, updated_at) VALUES (?, NULL, 'Same Name', 'RESERVED', 'Legacy', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", event);
            jdbc.update("INSERT INTO notifications(user_id, actor_user_id, event_id, message, is_read, created_at, updated_at) VALUES (?, ?, ?, 'received notice', FALSE, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", userA, userB, event);
            final long target = userA;
            transactions.executeWithoutResult(status -> {
                scrubber.scrubKnownCopies(target);
                assertNull(jdbc.queryForObject("SELECT message FROM reservations WHERE gift_id=? AND user_id=?", String.class, gift, target));
                status.setRollbackOnly();
            });
            assertEquals("private-" + userA, jdbc.queryForObject("SELECT message FROM reservations WHERE gift_id=? AND user_id=?", String.class, gift, userA));
            assertEquals(3, jdbc.queryForObject("SELECT COUNT(*) FROM activities WHERE event_id=?", Integer.class, event));
            assertEquals(3, jdbc.queryForObject("SELECT COUNT(*) FROM notifications WHERE event_id=?", Integer.class, event));

            transactions.executeWithoutResult(status -> scrubber.scrubKnownCopies(target));
            assertNull(jdbc.queryForObject("SELECT message FROM reservations WHERE gift_id=? AND user_id=?", String.class, gift, userA));
            assertNull(jdbc.queryForObject("SELECT message FROM contributions WHERE gift_id=? AND user_id=?", String.class, groupGift, userA));
            assertEquals("private-" + userB, jdbc.queryForObject("SELECT message FROM reservations WHERE gift_id=? AND user_id=?", String.class, gift, userB));
            assertEquals("pledge-" + userB, jdbc.queryForObject("SELECT message FROM contributions WHERE gift_id=? AND user_id=?", String.class, groupGift, userB));
            assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM reservations WHERE gift_id=? AND status='ACTIVE'", Integer.class, gift));
            assertEquals(200L, jdbc.queryForObject("SELECT SUM(amount_inr) FROM contributions WHERE gift_id=? AND status='ACTIVE'", Long.class, groupGift));
            assertEquals(2, jdbc.queryForObject("SELECT COUNT(*) FROM activities WHERE event_id=?", Integer.class, event));
            assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM activities WHERE event_id=? AND actor_user_id IS NULL", Integer.class, event));
            assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM notifications WHERE event_id=?", Integer.class, event));
        } finally {
            if (event != null) {
                jdbc.update("DELETE FROM activities WHERE event_id=?", event);
                jdbc.update("DELETE FROM notifications WHERE event_id=?", event);
                jdbc.update("DELETE FROM reservations WHERE gift_id IN (SELECT id FROM gifts WHERE event_id=?)", event);
                jdbc.update("DELETE FROM contributions WHERE gift_id IN (SELECT id FROM gifts WHERE event_id=?)", event);
                jdbc.update("DELETE FROM gifts WHERE event_id=?", event);
                jdbc.update("DELETE FROM events WHERE id=?", event);
            }
            if (userA != null) jdbc.update("DELETE FROM users WHERE id=?", userA);
            if (userB != null) jdbc.update("DELETE FROM users WHERE id=?", userB);
        }
    }
}
