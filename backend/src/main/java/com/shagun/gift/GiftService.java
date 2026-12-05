package com.shagun.gift;

import com.shagun.common.ApiException;
import com.shagun.contribution.ContributionRepository;
import com.shagun.event.Event;
import com.shagun.event.EventService;
import com.shagun.gift.GiftDtos.GiftRequest;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.reservation.ReservationRepository;
import com.shagun.notification.NotificationService;
import com.shagun.upload.UploadService;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class GiftService {
    private final EventService eventService;
    private final GiftRepository gifts;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final GiftViewAssembler assembler;
    private final NotificationService notifications;
    private final UploadService uploads;

    public GiftService(EventService eventService, GiftRepository gifts, ReservationRepository reservations,
                       ContributionRepository contributions, GiftViewAssembler assembler, NotificationService notifications, UploadService uploads) {
        this.eventService = eventService;
        this.gifts = gifts;
        this.reservations = reservations;
        this.contributions = contributions;
        this.assembler = assembler;
        this.notifications = notifications;
        this.uploads = uploads;
    }

    @Transactional(readOnly = true)
    public List<GiftResponse> list(long hostId, long eventId) {
        eventService.requireHostEvent(hostId, eventId);
        return assembler.forEvent(eventId, gifts.findByEventId(eventId), hostId);
    }

    @Transactional
    public List<GiftResponse> addAll(long hostId, long eventId, List<GiftRequest> requests) {
        Event event = eventService.requireHostEvent(hostId, eventId);
        for (GiftRequest r : requests) {
            uploads.requireOwnedIfLocal(hostId, r.imageUrl());
            Gift g = new Gift(event);
            apply(g, r);
            gifts.save(g);
        }
        return assembler.forEvent(eventId, gifts.findByEventId(eventId), hostId);
    }

    @Transactional
    public GiftResponse update(long hostId, long eventId, long giftId, GiftRequest r) {
        eventService.requireHostEvent(hostId, eventId);
        Gift g = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (!g.getEvent().getId().equals(eventId)) {
            throw ApiException.notFound("Gift not found");
        }
        if (g.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "Undo received status before editing this gift");
        long reserved = reservations.countActiveByGift(giftId);
        long pledged = contributions.sumActiveByGift(giftId);
        int newQty = r.quantity() == null ? 1 : r.quantity();
        boolean newAllow = (r.allowContributions() == null || r.allowContributions()) && newQty == 1;
        if (newQty < reserved) {
            throw ApiException.conflict("GIFT_IN_USE", "Guests have already reserved " + reserved + " of this gift");
        }
        if (r.priceInr() < pledged) {
            throw ApiException.conflict("GIFT_IN_USE", "Price can't be lower than the ₹" + pledged + " already pledged");
        }
        if (!newAllow && pledged > 0) {
            throw ApiException.conflict("GIFT_IN_USE", "Guests have already pledged money for this gift");
        }
        if (newQty > 1 && pledged > 0) {
            throw ApiException.conflict("GIFT_IN_USE", "Guests have already pledged money for this gift");
        }
        uploads.requireOwnedIfLocal(hostId, r.imageUrl());
        apply(g, r);
        notifications.notifyGiftGuests(hostId, eventId, giftId, "The host updated " + g.getTitle(), "मेज़बान ने " + g.getTitle() + " अपडेट किया");
        return assembler.one(g, hostId);
    }

    @Transactional
    public GiftResponse setReceived(long hostId, long eventId, long giftId, boolean received) {
        eventService.requireHostEvent(hostId, eventId);
        Gift gift = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (!gift.getEvent().getId().equals(eventId)) throw ApiException.notFound("Gift not found");
        long reserved = reservations.countActiveByGift(giftId);
        long pledged = contributions.sumActiveByGift(giftId);
        if (received && reserved < gift.getQuantity() && pledged < gift.getPriceInr()) {
            throw ApiException.conflict("GIFT_NOT_COMPLETE", "The whole gift must be reserved or fully funded first");
        }
        gift.setReceived(received);
        return assembler.one(gift, hostId);
    }

    @Transactional
    public void delete(long hostId, long eventId, long giftId) {
        eventService.requireHostEvent(hostId, eventId);
        Gift g = gifts.findByIdForUpdate(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (!g.getEvent().getId().equals(eventId)) {
            throw ApiException.notFound("Gift not found");
        }
        if (g.isReceived()) throw ApiException.conflict("GIFT_RECEIVED", "Undo received status before removing this gift");
        if (reservations.countActiveByGift(giftId) > 0 || contributions.sumActiveByGift(giftId) > 0) {
            throw ApiException.conflict("GIFT_IN_USE", "Guests have already reserved or pledged for this gift");
        }
        gifts.delete(g);
    }

    private void apply(Gift g, GiftRequest r) {
        int qty = r.quantity() == null ? 1 : r.quantity();
        g.setTitle(r.title().trim());
        g.setCategory(r.category());
        g.setPriority(r.priority());
        g.setPriceInr(r.priceInr());
        g.setQuantity(qty);
        g.setStoreName(blankToNull(r.storeName()));
        g.setProductUrl(blankToNull(r.productUrl()));
        g.setImageUrl(blankToNull(r.imageUrl()));
        g.setEmoji(blankToNull(r.emoji()));
        g.setHostNote(blankToNull(r.hostNote()));
        g.setAllowContributions((r.allowContributions() == null || r.allowContributions()) && qty == 1);
    }

    private static String blankToNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }
}
