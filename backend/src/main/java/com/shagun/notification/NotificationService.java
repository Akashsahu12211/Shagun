package com.shagun.notification;

import com.shagun.common.ApiException;
import com.shagun.common.Paging;
import com.shagun.contribution.ContributionRepository;
import com.shagun.event.Event;
import com.shagun.event.EventRepository;
import com.shagun.reservation.ReservationRepository;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class NotificationService {
    private final NotificationRepository notifications;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final EventRepository events;

    public NotificationService(NotificationRepository notifications, ReservationRepository reservations,
                               ContributionRepository contributions, EventRepository events) {
        this.notifications = notifications;
        this.reservations = reservations;
        this.contributions = contributions;
        this.events = events;
    }

    public record Response(Long id, Long eventId, Long giftId, String code, boolean host, String message, String messageHi, boolean read, Instant createdAt) {
        static Response from(Notification n, Event e, long userId) {
            return new Response(n.getId(), n.getEventId(), n.getGiftId(), e.getCode(), e.isHost(userId), n.getMessage(), n.getMessageHi(), n.isRead(), n.getCreatedAt());
        }
    }

    @Transactional(readOnly = true)
    public List<Response> list(long userId, int page, int size) {
        List<Notification> pageItems = notifications.findByUserIdOrderByCreatedAtDescIdDesc(userId,
                PageRequest.of(Paging.page(page), Paging.size(size))).getContent();
        Map<Long, Event> byId = events.findAllById(pageItems.stream().map(Notification::getEventId).distinct().toList())
                .stream().collect(Collectors.toMap(Event::getId, event -> event));
        return pageItems.stream().map(n -> Response.from(n, byId.get(n.getEventId()), userId)).toList();
    }

    @Transactional(readOnly = true)
    public long unread(long userId) { return notifications.countByUserIdAndReadFalse(userId); }

    @Transactional
    public void markRead(long userId, long id) {
        notifications.findByIdAndUserId(id, userId)
                .orElseThrow(() -> ApiException.notFound("Notification not found")).markRead();
    }

    @Transactional
    public void markAllRead(long userId) { notifications.markAllRead(userId); }

    public void create(long userId, long actorUserId, long eventId, Long giftId, String message) {
        create(userId, actorUserId, eventId, giftId, message, null);
    }

    public void create(long userId, long actorUserId, long eventId, Long giftId, String message, String messageHi) {
        notifications.save(new Notification(userId, actorUserId, eventId, giftId, truncate(message), truncate(messageHi)));
    }

    private static String truncate(String text) {
        if (text == null || text.length() <= 300) return text;
        int end = Character.isHighSurrogate(text.charAt(299)) && Character.isLowSurrogate(text.charAt(300)) ? 299 : 300;
        return text.substring(0, end);
    }

    public void notifyGiftGuests(long actorUserId, long eventId, long giftId, String message, String messageHi) {
        Set<Long> recipients = new HashSet<>();
        reservations.activeRefsByGift(giftId).forEach(ref -> recipients.add(ref.userId()));
        contributions.activeRefsByGift(giftId).forEach(ref -> recipients.add(ref.userId()));
        recipients.forEach(id -> create(id, actorUserId, eventId, giftId, message, messageHi));
    }

    public void notifyEventGuests(long actorUserId, long eventId, String message, String messageHi) {
        Set<Long> recipients = new HashSet<>();
        reservations.activeRefsByEvent(eventId).forEach(ref -> recipients.add(ref.userId()));
        contributions.activeRefsByEvent(eventId).forEach(ref -> recipients.add(ref.userId()));
        recipients.forEach(id -> create(id, actorUserId, eventId, null, message, messageHi));
    }
}
