package com.shagun.notification;

import com.shagun.common.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;

@Entity
@Table(name = "notifications")
public class Notification extends BaseEntity {
    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "event_id", nullable = false)
    private Long eventId;

    @Column(name = "gift_id")
    private Long giftId;

    @Column(nullable = false, length = 300)
    private String message;

    @Column(name = "is_read", nullable = false)
    private boolean read;

    protected Notification() {}

    public Notification(long userId, long eventId, Long giftId, String message) {
        this.userId = userId;
        this.eventId = eventId;
        this.giftId = giftId;
        this.message = message;
    }

    public Long getUserId() { return userId; }
    public Long getEventId() { return eventId; }
    public Long getGiftId() { return giftId; }
    public String getMessage() { return message; }
    public boolean isRead() { return read; }
    public void markRead() { read = true; }
}
