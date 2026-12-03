package com.shagun.registry;

import com.shagun.common.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;

@Entity
@Table(name = "event_visits")
public class EventVisit extends BaseEntity {
    @Column(name = "event_id", nullable = false)
    private Long eventId;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    protected EventVisit() {}

    public Long getEventId() { return eventId; }
    public Long getUserId() { return userId; }

    public EventVisit(Long eventId, Long userId) {
        this.eventId = eventId;
        this.userId = userId;
    }
}
