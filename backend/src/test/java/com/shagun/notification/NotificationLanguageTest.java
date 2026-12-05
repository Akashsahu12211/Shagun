package com.shagun.notification;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

import com.shagun.contribution.ContributionRepository;
import com.shagun.event.EventRepository;
import com.shagun.reservation.ReservationRepository;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

class NotificationLanguageTest {
    @Test
    void storesHindiAndDoesNotSplitEmojiAtLengthLimit() {
        var repository = mock(NotificationRepository.class);
        var service = new NotificationService(repository, mock(ReservationRepository.class),
                mock(ContributionRepository.class), mock(EventRepository.class));
        String longMessage = "x".repeat(299) + "🎁" + "end";
        service.create(1, 2, 3, null, longMessage, longMessage);
        var saved = ArgumentCaptor.forClass(Notification.class);
        verify(repository).save(saved.capture());
        assertEquals("x".repeat(299), saved.getValue().getMessage());
        assertEquals("x".repeat(299), saved.getValue().getMessageHi());
    }
}
