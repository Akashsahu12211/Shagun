package com.shagun.user;

import static org.junit.jupiter.api.Assertions.*;

import com.shagun.common.ApiException;
import com.shagun.upload.DeletedUploadCleanup;
import com.shagun.security.JwtService;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.support.TransactionTemplate;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
class AccountDeletionIT {
    private static final Path DIRECTORY = Path.of(System.getProperty("java.io.tmpdir"), "shagun-account-it-" + UUID.randomUUID());
    @Autowired JdbcTemplate jdbc;
    @Autowired AccountDeletionService deletion;
    @Autowired DeletedUploadCleanup cleanup;
    @Autowired JwtService jwt;
    @Autowired MockMvc mvc;
    @Autowired TransactionTemplate transactions;

    @DynamicPropertySource
    static void config(DynamicPropertyRegistry registry) {
        String db = System.getenv("DB_URL");
        if (db == null || !db.matches("jdbc:mysql://[^/]+/shagun_account_it(?:\\?.*)?"))
            throw new IllegalStateException("Set DB_URL to a dedicated shagun_account_it database");
        registry.add("UPLOAD_DIRECTORY", () -> DIRECTORY.toString());
    }

    @AfterAll static void removeDirectory() throws Exception { Files.deleteIfExists(DIRECTORY); }

    private static String phone() {
        return "+91" + String.format("%010d", java.util.concurrent.ThreadLocalRandom.current().nextLong(1_000_000_000L, 9_999_999_999L));
    }

    @Test void deletesIdentifiableAccountDataAndQueuesPhotoWithoutChangingOtherCommitments() throws Exception {
        String p = phone(), otherPhone = phone(), code = "account-" + UUID.randomUUID().toString().substring(0, 12);
        String filename = UUID.randomUUID().toString().replace("-", "") + ".png";
        Long user = null, other = null, event = null;
        try {
            Files.createDirectories(DIRECTORY);
            Files.write(DIRECTORY.resolve(filename), new byte[]{1, 2, 3});
            jdbc.update("INSERT INTO users(mobile,name,created_at,updated_at) VALUES (?, 'Delete Me', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", p);
            user = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, p);
            jdbc.update("INSERT INTO users(mobile,name,created_at,updated_at) VALUES (?, 'Other Guest', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", otherPhone);
            other = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, otherPhone);
            jdbc.update("INSERT INTO uploads(user_id,filename,created_at,updated_at) VALUES (?,?,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", user, filename);
            jdbc.update("INSERT INTO events(host_id,code,title,occasion,event_date,city,visibility,status,cover_url,created_at,updated_at) VALUES (?,?,'Personal title','WEDDING','2027-01-01','Delhi','ANYONE_WITH_LINK','PUBLISHED',?,UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", user, code, "/files/" + filename);
            event = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
            jdbc.update("INSERT INTO gifts(event_id,title,category,priority,price_inr,quantity,image_url,host_note,created_at,updated_at) VALUES (?,'Private gift','OTHER','HIGH',1000,1,?,'private note',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", event, "/files/" + filename);
            long gift = jdbc.queryForObject("SELECT id FROM gifts WHERE event_id=?", Long.class, event);
            jdbc.update("INSERT INTO contributions(gift_id,user_id,amount_inr,message,status,created_at,updated_at) VALUES (?,?,300,'other guest message','ACTIVE',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", gift, other);
            jdbc.update("INSERT INTO activities(event_id,actor_user_id,actor_name,type,gift_title,created_at,updated_at) VALUES (?,?,'Other Guest','CONTRIBUTED','Private gift',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", event, other);

            final long target = user;
            assertThrows(IllegalStateException.class, () -> transactions.executeWithoutResult(status -> {
                deletion.delete(target);
                throw new IllegalStateException("simulated failure");
            }));
            assertEquals(p, jdbc.queryForObject("SELECT mobile FROM users WHERE id=?", String.class, user));
            assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM uploads WHERE filename=?", Integer.class, filename));
            assertTrue(Files.exists(DIRECTORY.resolve(filename)));
            deletion.delete(user);

            assertNull(jdbc.queryForObject("SELECT mobile FROM users WHERE id=?", String.class, user));
            assertEquals("Deleted user", jdbc.queryForObject("SELECT name FROM users WHERE id=?", String.class, user));
            assertEquals(1, jdbc.queryForObject("SELECT deleted FROM users WHERE id=?", Integer.class, user));
            assertEquals("DELETED", jdbc.queryForObject("SELECT status FROM events WHERE id=?", String.class, event));
            assertEquals("Deleted registry", jdbc.queryForObject("SELECT title FROM events WHERE id=?", String.class, event));
            assertEquals("Deleted gift", jdbc.queryForObject("SELECT title FROM gifts WHERE id=?", String.class, gift));
            assertEquals("other guest message", jdbc.queryForObject("SELECT message FROM contributions WHERE gift_id=? AND user_id=?", String.class, gift, other));
            assertEquals(300L, jdbc.queryForObject("SELECT amount_inr FROM contributions WHERE gift_id=? AND user_id=?", Long.class, gift, other));
            assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM uploads WHERE filename=?", Integer.class, filename));
            cleanup.removeQueuedFiles();
            assertFalse(Files.exists(DIRECTORY.resolve(filename)));
            assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM pending_file_deletions WHERE filename=?", Integer.class, filename));
        } finally {
            if (event != null) {
                jdbc.update("DELETE FROM activities WHERE event_id=?", event);
                jdbc.update("DELETE FROM notifications WHERE event_id=?", event);
                jdbc.update("DELETE FROM contributions WHERE gift_id IN (SELECT id FROM gifts WHERE event_id=?)", event);
                jdbc.update("DELETE FROM gifts WHERE event_id=?", event);
                jdbc.update("DELETE FROM events WHERE id=?", event);
            }
            if (user != null) { jdbc.update("DELETE FROM uploads WHERE user_id=?", user); jdbc.update("DELETE FROM users WHERE id=?", user); }
            if (other != null) jdbc.update("DELETE FROM users WHERE id=?", other);
            jdbc.update("DELETE FROM pending_file_deletions WHERE filename=?", filename);
            Files.deleteIfExists(DIRECTORY.resolve(filename));
        }
    }

    @Test void unattributedLegacyDataStopsDeletionWithoutChangingAccount() throws Exception {
        String p = phone(), code = "legacy-" + UUID.randomUUID().toString().substring(0, 12);
        Long user = null, event = null;
        try {
            jdbc.update("INSERT INTO users(mobile,name,created_at,updated_at) VALUES (?, 'Same Name', UTC_TIMESTAMP(6), UTC_TIMESTAMP(6))", p);
            user = jdbc.queryForObject("SELECT id FROM users WHERE mobile=?", Long.class, p);
            jdbc.update("INSERT INTO events(host_id,code,title,occasion,event_date,city,visibility,status,created_at,updated_at) VALUES (?,?,'Test','WEDDING','2027-01-01','Delhi','ANYONE_WITH_LINK','PUBLISHED',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", user, code);
            event = jdbc.queryForObject("SELECT id FROM events WHERE code=?", Long.class, code);
            jdbc.update("INSERT INTO activities(event_id,actor_user_id,actor_name,type,gift_title,created_at,updated_at) VALUES (?,NULL,'Same Name','RESERVED','Gift',UTC_TIMESTAMP(6),UTC_TIMESTAMP(6))", event);
            final long target = user;
            ApiException error = assertThrows(ApiException.class, () -> deletion.delete(target));
            assertEquals("DELETION_REQUIRES_SUPPORT", error.getCode());
            mvc.perform(delete("/api/v1/me").header("Authorization", "Bearer " + jwt.createAccessToken(user, p, 0)))
                    .andExpect(status().isConflict())
                    .andExpect(jsonPath("$.code").value("DELETION_REQUIRES_SUPPORT"));
            assertEquals(p, jdbc.queryForObject("SELECT mobile FROM users WHERE id=?", String.class, user));
            assertEquals("PUBLISHED", jdbc.queryForObject("SELECT status FROM events WHERE id=?", String.class, event));
            assertEquals(1, jdbc.queryForObject("SELECT COUNT(*) FROM activities WHERE event_id=?", Integer.class, event));
            assertEquals(0, jdbc.queryForObject("SELECT COUNT(*) FROM auth_phone_locks", Integer.class));
        } finally {
            if (event != null) { jdbc.update("DELETE FROM activities WHERE event_id=?", event); jdbc.update("DELETE FROM events WHERE id=?", event); }
            if (user != null) jdbc.update("DELETE FROM users WHERE id=?", user);
        }
    }
}
