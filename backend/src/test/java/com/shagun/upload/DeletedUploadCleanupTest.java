package com.shagun.upload;

import static org.mockito.Mockito.*;

import java.io.IOException;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

class DeletedUploadCleanupTest {
    @Test void failedFileDeletionRemainsQueuedForRetry() throws Exception {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        FileStorage storage = mock(FileStorage.class);
        String name = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.png";
        when(jdbc.queryForList(anyString(), eq(String.class))).thenReturn(List.of(name));
        doThrow(new IOException("temporary failure")).doNothing().when(storage).delete(name);
        DeletedUploadCleanup cleanup = new DeletedUploadCleanup(jdbc, storage);
        cleanup.removeQueuedFiles();
        verify(jdbc, never()).update(anyString(), eq(name));
        cleanup.removeQueuedFiles();
        verify(jdbc).update("DELETE FROM pending_file_deletions WHERE filename=?", name);
    }
}
