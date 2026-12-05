package com.shagun.contribution;

import com.shagun.activity.ActivityService;
import com.shagun.activity.ActivityType;
import com.shagun.common.ApiException;
import com.shagun.event.Event;
import com.shagun.event.EventService;
import com.shagun.gift.Gift;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.gift.GiftRepository;
import com.shagun.gift.GiftViewAssembler;
import com.shagun.reservation.ReservationRepository;
import com.shagun.user.User;
import com.shagun.user.UserService;
import com.shagun.notification.NotificationService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ContributionService {
    public static final long MIN_PLEDGE_INR = 100;

    private final GiftRepository gifts;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final UserService userService;
    private final EventService eventService;
    private final ActivityService activity;
    private final GiftViewAssembler assembler;
    private final NotificationService notifications;

    public ContributionService(GiftRepository gifts, ReservationRepository reservations,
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
    public GiftResponse contribute(long userId, long giftId, long amountInr, String message) {
        // Lock the gift row first: later reads in this transaction must see every committed change.
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "This gift has already been received");
        User user = userService.require(userId);
        if (!user.isProfileComplete()) {
            throw ApiException.badRequest("PROFILE_INCOMPLETE", "Please add your name before contributing");
        }
        Event event = eventService.requireViewableForCommitment(gift.getEvent().getId(), userId);
        if (event.isHost(userId)) {
            throw ApiException.forbidden("You can't contribute to your own registry");
        }
        if (!gift.isAllowContributions() || gift.getQuantity() != 1) {
            throw ApiException.badRequest("GROUP_GIFT_DISABLED", "Group gifting is not enabled for this gift");
        }
        if (reservations.countActiveByGift(giftId) > 0) {
            throw ApiException.conflict("GIFT_RESERVED", "This gift has already been reserved by someone");
        }
        if (contributions.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ContributionStatus.ACTIVE).isPresent()) {
            throw ApiException.conflict("ALREADY_PLEDGED", "You have already pledged for this gift. Cancel it to change the amount.");
        }
        long remaining = gift.getPriceInr() - contributions.sumActiveByGift(giftId);
        if (remaining <= 0) {
            throw ApiException.conflict("GIFT_FUNDED", "This gift is already fully funded");
        }
        long min = Math.min(MIN_PLEDGE_INR, remaining);
        if (amountInr < min) {
            throw ApiException.badRequest("AMOUNT_TOO_LOW", "Minimum contribution is ₹" + min);
        }
        if (amountInr > remaining) {
            throw ApiException.badRequest("AMOUNT_TOO_HIGH", "Only ₹" + remaining + " is left to fund this gift");
        }
        String msg = message == null || message.isBlank() ? null : message.trim();
        contributions.save(new Contribution(gift, user, amountInr, msg));
        activity.record(event.getId(), user, ActivityType.CONTRIBUTED, gift.getTitle(), amountInr);
        notifications.create(event.getHost().getId(), user.getId(), event.getId(), gift.getId(), user.displayName() + " pledged ₹" + amountInr + " for " + gift.getTitle(), user.displayName() + " ने " + gift.getTitle() + " के लिए ₹" + amountInr + " का वादा किया");
        return assembler.one(gift, userId);
    }

    @Transactional(readOnly = true)
    public String getMessage(long userId, long giftId) {
        return contributions.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ContributionStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active pledge for this gift")).getMessage();
    }

    @Transactional
    public GiftResponse updateMessage(long userId, long giftId, String message) {
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        Contribution contribution = contributions.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ContributionStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active pledge for this gift"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "The host has marked this gift as received");
        contribution.setMessage(message == null || message.isBlank() ? null : message.trim());
        return assembler.one(gift, userId);
    }

    @Transactional
    public GiftResponse cancel(long userId, long giftId) {
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (gift.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "The host has marked this gift as received");
        User user = userService.require(userId);
        Contribution c = contributions.findFirstByGiftIdAndUserIdAndStatus(giftId, userId, ContributionStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("You have no active pledge for this gift"));
        c.setStatus(ContributionStatus.CANCELLED);
        activity.record(gift.getEvent().getId(), user, ActivityType.CONTRIBUTION_CANCELLED, gift.getTitle(), c.getAmountInr());
        notifications.create(gift.getEvent().getHost().getId(), user.getId(), gift.getEvent().getId(), gift.getId(), user.displayName() + " withdrew their pledge for " + gift.getTitle(), user.displayName() + " ने " + gift.getTitle() + " के लिए योगदान का वादा वापस लिया");
        return assembler.one(gift, userId);
    }
}
