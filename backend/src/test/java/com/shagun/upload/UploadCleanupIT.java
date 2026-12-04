package com.shagun.upload;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

/** Run explicitly against a dedicated disposable MySQL database, never a user's database. */
@SpringBootTest
class UploadCleanupIT {
    private static final Path DIRECTORY = Path.of(System.getProperty("java.io.tmpdir"),
            "shagun-cleanup-it-" + UUID.randomUUID());
    @Autowired UploadService service;
    @Autowired JdbcTemplate jdbc;

    @DynamicPropertySource
    static void storageDirectory(DynamicPropertyRegistry registry) {
        String db = System.getenv("DB_URL");
        if (db == null || !db.matches("jdbc:mysql://[^/]+/shagun_cleanup_it(?:\\?.*)?"))
            throw new IllegalStateException("Set DB_URL to a dedicated shagun_cleanup_it database");
        registry.add("UPLOAD_DIRECTORY", () -> DIRECTORY.toString());
    }

    @AfterAll
    static void removeDirectory() throws Exception {
        Files.deleteIfExists(DIRECTORY);
    }

    private static String name() { return UUID.randomUUID().toString().replace("-", "") + ".png"; }

    @Test
    void cleanupDeletesOnlyOldUnattachedImagesAfterTransactionCommits() throws Exception {
        String mobile = "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
        String code = "cleanup-" + UUID.randomUUID().toString().substring(0, 12);
        String old = name(), recent = name(), cover = name(), gift = name();
        List<String> names = List.of(old, recent, cover, gift);
        Long userId = null, eventId = null;
        try {
            Files.createDirectories(DIRECTORY);
            jdbc.update("INSERT INTO users(mobile, name, created_at, updated_at) VALUES (?, 'Cleanup test', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", mobile);
            userId = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, mobile);
            for (String filename : names) {
                Files.write(DIRECTORY.resolve(filename), new byte[]{1, 2, 3});
                int days = filename.equals(recent) ? 0 : 3;
                jdbc.update("INSERT INTO uploads(user_id, filename, created_at, updated_at) VALUES (?, ?, DATE_SUB(UTC_TIMESTAMP(6), INTERVAL ? DAY), UTC_TIMESTAMP(6))", userId, filename, days);
            }
            jdbc.update("INSERT INTO events(host_id, code, title, occasion, event_date, city, visibility, status, cover_url, created_at, updated_at) VALUES (?, ?, 'Cleanup', 'WEDDING', '2027-01-01', 'Delhi', 'PUBLIC', 'LIVE', ?, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", userId, code, "/files/" + cover);
            eventId = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
            jdbc.update("INSERT INTO gifts(event_id, title, category, priority, price_inr, quantity, image_url, created_at, updated_at) VALUES (?, 'Gift', 'OTHER', 'HIGH', 100, 1, ?, UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", eventId, "/files/" + gift);

            service.removeOldOrphans();

            assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM uploads WHERE filename=?", Integer.class, old));
            assertFalse(Files.exists(DIRECTORY.resolve(old)), "orphan file is deleted after commit");
            for (String kept : List.of(recent, cover, gift)) {
                assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM uploads WHERE filename=?", Integer.class, kept));
                assertTrue(Files.exists(DIRECTORY.resolve(kept)), "recent or attached file remains: " + kept);
            }
        } finally {
            if (eventId != null) {
                jdbc.update("DELETE FROM gifts WHERE event_id=?", eventId);
                jdbc.update("DELETE FROM events WHERE id=?", eventId);
            }
            if (userId != null) {
                jdbc.update("DELETE FROM uploads WHERE user_id=?", userId);
                jdbc.update("DELETE FROM users WHERE id=?", userId);
            }
            for (String filename : names) Files.deleteIfExists(DIRECTORY.resolve(filename));
        }
    }
}
