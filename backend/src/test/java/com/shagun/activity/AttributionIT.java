package com.shagun.activity;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.shagun.notification.NotificationService;
import com.shagun.user.UserRepository;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.transaction.support.TransactionTemplate;

/** Explicitly run against the disposable CI database, not a user's database. */
@SpringBootTest
class AttributionIT {
    @Autowired JdbcTemplate jdbc;
    @Autowired UserRepository users;
    @Autowired ActivityService activities;
    @Autowired NotificationService notifications;
    @Autowired TransactionTemplate transactions;

    @DynamicPropertySource
    static void requireDedicatedDatabase(DynamicPropertyRegistry registry) {
        String db = System.getenv("DB_URL");
        if (db == null || !db.matches("jdbc:mysql://[^/]+/shagun_cleanup_it(?:\\?.*)?"))
            throw new IllegalStateException("Set DB_URL to a dedicated shagun_cleanup_it database");
    }

    @Test void persistedRecordsDistinguishActorsWithTheSameName() {
        String mobile = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        String secondMobile = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        String code = "actor-" + UUID.randomUUID().toString().substring(0, 12);
        Long userId = null, secondUserId = null, eventId = null;
        try {
            jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Same Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", mobile);
            userId = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, mobile);
            jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Same Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", secondMobile);
            secondUserId = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, secondMobile);
            jdbc.update("INSERT INTO events(host_id, code, title, occasion, event_date, city, visibility, status, created_at, updated_at) VALUES (?, ?, 'Test', 'WEDDING', '2027-01-01', 'Delhi', 'PUBLIC', 'LIVE', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", userId, code);
            eventId = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
            final long actor = userId, other = secondUserId, event = eventId;
            transactions.executeWithoutResult(status -> {
                activities.record(event, users.findById(actor).orElseThrow(), ActivityType.RESERVED, "Test gift", null);
                activities.record(event, users.findById(other).orElseThrow(), ActivityType.RESERVED, "Other gift", null);
                notifications.create(other, actor, event, null, "Same Name reserved Test gift");
            });
            assertEquals(userId, jdbc.queryForObject("SELECT actor_user_id FROM activities WHERE event_id=? AND gift_title='Test gift'", Long.class, eventId));
            assertEquals(secondUserId, jdbc.queryForObject("SELECT actor_user_id FROM activities WHERE event_id=? AND gift_title='Other gift'", Long.class, eventId));
            assertEquals(userId, jdbc.queryForObject("SELECT actor_user_id FROM notifications WHERE event_id=?", Long.class, eventId));
        } finally {
            if (eventId != null) {
                jdbc.update("DELETE FROM activities WHERE event_id=?", eventId);
                jdbc.update("DELETE FROM notifications WHERE event_id=?", eventId);
                jdbc.update("DELETE FROM events WHERE id=?", eventId);
            }
            if (userId != null) jdbc.update("DELETE FROM users WHERE id=?", userId);
            if (secondUserId != null) jdbc.update("DELETE FROM users WHERE id=?", secondUserId);
        }
    }
}
