package com.shagun.reservation;

import com.shagun.activity.ActivityService;
import com.shagun.activity.ActivityType;
import com.shagun.common.ApiException;
import com.shagun.contribution.ContributionRepository;
import com.shagun.event.Event;
import com.shagun.event.EventService;
import com.shagun.gift.Gift;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.gift.GiftRepository;
import com.shagun.gift.GiftViewAssembler;
import com.shagun.user.User;
import com.shagun.user.UserService;
import com.shagun.notification.NotificationService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ReservationService {
    private final GiftRepository gifts;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final UserService userService;
    private final EventService eventService;
    private final ActivityService activity;
    private final GiftViewAssembler assembler;
    private final NotificationService notifications;

    public ReservationService(GiftRepository gifts, ReservationRepository reservations,
                              ContributionRepository contributions, UserService userService,
                              EventService eventService, ActivityService activity, GiftViewAssembler assembler,
                              NotificationService notifications) {
        this.gifts = gifts;
        this.reservations = reservations;
        this.contributions = contributions;
        this.userService = userService;
        this.eventService = eventService;
        this.activity = activity;
        this.assembler = assembler;
        this.notifications = notifications;
    }

    @Transactional
    public GiftResponse reserve(long userId, long giftId, String message) {
        // Lock the gift row first: later reads in this transaction must see every committed change.
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "This gift has already been received");
        User user = userService.require(userId);
        if (!user.isProfileComplete()) {
            throw ApiException.badRequest("PROFILE_INCOMPLETE", "Please add your name before reserving a gift");
        }
        Event event = eventService.requireViewableForCommitment(gift.getEvent().getId(), userId);
        if (event.isHost(userId)) {
            throw ApiException.forbidden("You can't reserve gifts from your own registry");
        }
        if (reservations.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ReservationStatus.ACTIVE).isPresent()) {
            throw ApiException.conflict("ALREADY_RESERVED_BY_YOU", "You have already reserved this gift");
        }
        if (contributions.sumActiveByGift(giftId) > 0) {
            throw ApiException.conflict("GIFT_FUNDING", "Guests are already contributing to this gift");
        }
        if (reservations.countActiveByGift(giftId) >= gift.getQuantity()) {
            throw ApiException.conflict("GIFT_RESERVED", "Someone has just reserved this gift");
        }
        reservations.save(new Reservation(gift, user, clean(message)));
        activity.record(event.getId(), user, ActivityType.RESERVED, gift.getTitle(), null);
        notifications.create(event.getHost().getId(), user.getId(), event.getId(), gift.getId(), user.displayName() + " reserved " + gift.getTitle(), user.displayName() + " ने " + gift.getTitle() + " आरक्षित किया");
        return assembler.one(gift, userId);
    }

    @Transactional(readOnly = true)
    public String getMessage(long userId, long giftId) {
        return reservations.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ReservationStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active reservation for this gift")).getMessage();
    }

    @Transactional
    public GiftResponse updateMessage(long userId, long giftId, String message) {
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        Reservation reservation = reservations.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ReservationStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active reservation for this gift"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "The host has marked this gift as received");
        reservation.setMessage(clean(message));
        return assembler.one(gift, userId);
    }

    @Transactional
    public GiftResponse cancel(long userId, long giftId) {
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "The host has marked this gift as received");
        User user = userService.require(userId);
        Reservation r = reservations.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ReservationStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active reservation for this gift"));
        r.setStatus(ReservationStatus.CANCELLED);
        activity.record(gift.getEvent().getId(), user, ActivityType.RESERVATION_CANCELLED, gift.getTitle(), null);
        notifications.create(gift.getEvent().getHost().getId(), user.getId(), gift.getEvent().getId(), gift.getId(), user.displayName() + " cancelled their reservation of " + gift.getTitle(), user.displayName() + " ने " + gift.getTitle() + " का आरक्षण रद्द किया");
        return assembler.one(gift, userId);
    }

    static String clean(String message) {
        return message == null || message.isBlank() ? null : message.trim();
    }
}
