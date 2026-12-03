package com.shagun.contribution;

import com.shagun.common.BaseEntity;
import com.shagun.gift.Gift;
import com.shagun.user.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/** A pledge: the guest promises an amount and hands it to the host directly. No money moves through the app. */
@Entity
@Table(name = "contributions")
public class Contribution extends BaseEntity {
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "gift_id")
    private Gift gift;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id")
    private User user;

    @Column(name = "amount_inr", nullable = false)
    private long amountInr;

    @Column(length = 300)
    private String message;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 12)
    private ContributionStatus status = ContributionStatus.ACTIVE;

    protected Contribution() {}

    public Contribution(Gift gift, User user, long amountInr, String message) {
        this.gift = gift;
        this.user = user;
        this.amountInr = amountInr;
        this.message = message;
    }

    public Gift getGift() { return gift; }
    public User getUser() { return user; }
    public long getAmountInr() { return amountInr; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public ContributionStatus getStatus() { return status; }
    public void setStatus(ContributionStatus status) { this.status = status; }
}
