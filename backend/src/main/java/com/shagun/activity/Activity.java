package com.shagun.activity;

import com.shagun.common.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;

@Entity
@Table(name = "activities")
public class Activity extends BaseEntity {
    @Column(name = "event_id", nullable = false)
    private Long eventId;

    @Column(name = "actor_name", nullable = false, length = 100)
    private String actorName;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 24)
    private ActivityType type;

    @Column(name = "gift_title", nullable = false, length = 150)
    private String giftTitle;

    @Column(name = "amount_inr")
    private Long amountInr;

    protected Activity() {}

    public Activity(Long eventId, String actorName, ActivityType type, String giftTitle, Long amountInr) {
        this.eventId = eventId;
        this.actorName = actorName;
        this.type = type;
        this.giftTitle = giftTitle;
        this.amountInr = amountInr;
    }

    public String getActorName() { return actorName; }
    public ActivityType getType() { return type; }
    public String getGiftTitle() { return giftTitle; }
    public Long getAmountInr() { return amountInr; }
}
