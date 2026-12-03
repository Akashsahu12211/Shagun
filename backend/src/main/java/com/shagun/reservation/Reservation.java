package com.shagun.reservation;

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

@Entity
@Table(name = "reservations")
public class Reservation extends BaseEntity {
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "gift_id")
    private Gift gift;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id")
    private User user;

    @Column(length = 300)
    private String message;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 12)
    private ReservationStatus status = ReservationStatus.ACTIVE;

    protected Reservation() {}

    public Reservation(Gift gift, User user, String message) {
        this.gift = gift;
        this.user = user;
        this.message = message;
    }

    public Gift getGift() { return gift; }
    public User getUser() { return user; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public ReservationStatus getStatus() { return status; }
    public void setStatus(ReservationStatus status) { this.status = status; }
}
