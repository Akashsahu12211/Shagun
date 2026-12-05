package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.*;

import com.shagun.activity.Activity;
import com.shagun.activity.ActivityRepository;
import com.shagun.activity.ActivityService;
import com.shagun.activity.ActivityType;
import com.shagun.notification.Notification;
import com.shagun.notification.NotificationRepository;
import com.shagun.notification.NotificationService;
import com.shagun.user.User;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

class AttributionTest {
    @Test void activityRecordsTheActorSeparatelyFromTheDisplayName() {
        ActivityRepository repository = mock(ActivityRepository.class);
        User actor = mock(User.class);
        when(actor.getId()).thenReturn(42L);
        when(actor.displayName()).thenReturn("Shared Name");
        new ActivityService(repository).record(3, actor, ActivityType.RESERVED, "Gift", null);
        ArgumentCaptor<Activity> saved = ArgumentCaptor.forClass(Activity.class);
        verify(repository).save(saved.capture());
        assertEquals(42L, saved.getValue().getActorUserId());
        assertEquals("Shared Name", saved.getValue().getActorName());
    }

    @Test void notificationTracksSenderAndRecipientSeparately() {
        NotificationRepository repository = mock(NotificationRepository.class);
        NotificationService service = new NotificationService(repository, null, null, null);
        service.create(8, 42, 3, 4L, "Shared Name reserved Gift");
        ArgumentCaptor<Notification> saved = ArgumentCaptor.forClass(Notification.class);
        verify(repository).save(saved.capture());
        assertEquals(8L, saved.getValue().getUserId());
        assertEquals(42L, saved.getValue().getActorUserId());
    }
}
