package com.shagun.upload;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.shagun.event.EventRepository;
import com.shagun.gift.GiftRepository;
import com.shagun.user.UserRepository;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.support.TransactionSynchronizationManager;

class UploadCleanupTest {
    @Test
    void keepsReferencedFilesAndDeletesUnreferencedAfterCommit() throws Exception {
        FileStorage storage = mock(FileStorage.class);
        UploadRepository uploads = mock(UploadRepository.class);
        UserRepository users = mock(UserRepository.class);
        EventRepository events = mock(EventRepository.class);
        GiftRepository gifts = mock(GiftRepository.class);
        String used = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.png";
        String orphan = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb.png";
        Upload usedUpload = new Upload(1, used);
        Upload orphanUpload = new Upload(1, orphan);
        when(uploads.oldUnreferenced(any(), any())).thenReturn(List.of(usedUpload, orphanUpload));
        when(uploads.findByFilenameForUpdate(used)).thenReturn(java.util.Optional.of(usedUpload));
        when(uploads.findByFilenameForUpdate(orphan)).thenReturn(java.util.Optional.of(orphanUpload));
        when(events.existsByCoverUrl("/files/" + used)).thenReturn(true);
        UploadService service = new UploadService(new ImageProcessor(), storage, uploads, users, events, gifts, 30);
        TransactionSynchronizationManager.initSynchronization();
        try {
            service.removeOldOrphans();
            verify(uploads, never()).delete(usedUpload);
            verify(uploads).delete(orphanUpload);
            verify(storage, never()).delete(anyString());
            TransactionSynchronizationManager.getSynchronizations().forEach(s -> s.afterCommit());
            verify(storage).delete(orphan);
            verify(storage, never()).delete(used);
        } finally {
            TransactionSynchronizationManager.clearSynchronization();
        }
    }
}
