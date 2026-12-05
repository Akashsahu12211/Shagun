package com.shagun.upload;

import java.io.IOException;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Retries physical deletion after the upload record has been removed transactionally. */
@Service
public class DeletedUploadCleanup {
    private static final Logger LOG = LoggerFactory.getLogger(DeletedUploadCleanup.class);
    private final JdbcTemplate jdbc;
    private final FileStorage storage;

    public DeletedUploadCleanup(JdbcTemplate jdbc, FileStorage storage) {
        this.jdbc = jdbc;
        this.storage = storage;
    }

    @Scheduled(fixedDelay = 60000)
    @Transactional
    public void removeQueuedFiles() {
        List<String> files = jdbc.queryForList("SELECT filename FROM pending_file_deletions ORDER BY created_at LIMIT 100 FOR UPDATE SKIP LOCKED", String.class);
        for (String filename : files) {
            try {
                storage.delete(filename);
                jdbc.update("DELETE FROM pending_file_deletions WHERE filename=?", filename);
            } catch (IOException | IllegalArgumentException error) {
                LOG.warn("Could not remove queued upload {}; will retry", filename, error);
            }
        }
    }
}
