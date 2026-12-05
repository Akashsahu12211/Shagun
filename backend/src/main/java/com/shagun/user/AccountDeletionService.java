package com.shagun.user;

import com.shagun.common.ApiException;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountDeletionService {
    private final UserRepository users;
    private final DeletionPreflight preflight;
    private final AttributedDataScrubber scrubber;
    private final JdbcTemplate jdbc;

    public AccountDeletionService(UserRepository users, DeletionPreflight preflight,
                                  AttributedDataScrubber scrubber, JdbcTemplate jdbc) {
        this.users = users;
        this.preflight = preflight;
        this.scrubber = scrubber;
        this.jdbc = jdbc;
    }

    /** The caller's authenticated mutation guard holds the user's lock until commit. */
    @Transactional
    public void delete(long userId) {
        User user = users.findByIdForUpdate(userId).orElseThrow(() -> ApiException.unauthorized("Account not found"));
        if (user.isDeleted()) throw ApiException.unauthorized("Account not found");
        if (preflight.inspect(userId).hasUnattributedLegacy())
            throw ApiException.conflict("DELETION_REQUIRES_SUPPORT",
                    "We cannot safely complete this automatically. Contact akashsahu4252@gmail.com for help.");

        String phone = user.getMobile();
        List<String> uploads = jdbc.queryForList("SELECT filename FROM uploads WHERE user_id = ? FOR UPDATE", String.class, userId);
        for (String filename : uploads) {
            jdbc.update("INSERT IGNORE INTO pending_file_deletions(filename, created_at) VALUES (?, UTC_TIMESTAMP(6))", filename);
            String url = "/files/" + filename;
            jdbc.update("UPDATE gifts SET image_url = NULL WHERE image_url = ?", url);
            jdbc.update("UPDATE events SET cover_url = NULL WHERE cover_url = ?", url);
        }
        jdbc.update("DELETE FROM uploads WHERE user_id = ?", userId);
        scrubber.scrubKnownCopies(userId);
        // Other guests' reservations and pledges remain attached to closed, anonymized registries.
        jdbc.update("DELETE FROM activities WHERE event_id IN (SELECT id FROM events WHERE host_id = ?)", userId);
        jdbc.update("DELETE FROM notifications WHERE event_id IN (SELECT id FROM events WHERE host_id = ?)", userId);
        jdbc.update("UPDATE gifts SET title = 'Deleted gift', category = 'OTHER', store_name = NULL, product_url = NULL, image_url = NULL, emoji = NULL, host_note = NULL WHERE event_id IN (SELECT id FROM events WHERE host_id = ?)", userId);
        jdbc.update("UPDATE events SET title = 'Deleted registry', occasion = 'OTHER', event_date = '1970-01-01', city = '', message = NULL, cover_url = NULL, status = 'DELETED' WHERE host_id = ?", userId);
        jdbc.update("DELETE FROM event_visits WHERE user_id = ?", userId);
        jdbc.update("DELETE FROM otp_tokens WHERE mobile = ?", phone);
        jdbc.update("DELETE FROM refresh_tokens WHERE user_id = ?", userId);
        user.anonymize();
    }
}
