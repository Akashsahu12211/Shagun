package com.shagun.event;

import com.shagun.common.ApiException;
import com.shagun.common.Paging;
import com.shagun.config.AppProperties;
import com.shagun.event.EventDtos.EventRequest;
import com.shagun.event.EventDtos.EventResponse;
import com.shagun.event.EventDtos.ShareResponse;
import com.shagun.gift.GiftRepository;
import com.shagun.user.User;
import com.shagun.user.UserRepository;
import com.shagun.notification.NotificationService;
import com.shagun.upload.UploadService;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class EventService {
    private final EventRepository events;
    private final UserRepository users;
    private final GiftRepository gifts;
    private final AppProperties props;
    private final NotificationService notifications;
    private final UploadService uploads;

    public EventService(EventRepository events, UserRepository users, GiftRepository gifts, AppProperties props, NotificationService notifications, UploadService uploads) {
        this.events = events;
        this.users = users;
        this.gifts = gifts;
        this.props = props;
        this.notifications = notifications;
        this.uploads = uploads;
    }

    @Transactional
    public EventResponse create(long hostId, EventRequest req) {
        User host = users.findById(hostId).orElseThrow(() -> ApiException.unauthorized("Account not found"));
        Event e = new Event(host, EventCodeGenerator.generate(req.title(), events::existsByCode));
        uploads.requireOwnedIfLocal(hostId, req.coverUrl());
        apply(e, req);
        return EventResponse.from(events.save(e), 0);
    }

    @Transactional(readOnly = true)
    public List<EventResponse> mine(long hostId, int page, int size) {
        List<Event> list = events.findByHostIdAndStatusNotOrderByCreatedAtDesc(hostId, EventStatus.DELETED, PageRequest.of(Paging.page(page), Paging.size(size)));
        Map<Long, Long> counts = new HashMap<>();
        if (!list.isEmpty()) {
            for (Object[] row : gifts.countByEventIds(list.stream().map(Event::getId).toList())) {
                counts.put((Long) row[0], (Long) row[1]);
            }
        }
        return list.stream().map(e -> EventResponse.from(e, counts.getOrDefault(e.getId(), 0L))).toList();
    }

    @Transactional(readOnly = true)
    public EventResponse get(long hostId, long eventId) {
        Event e = requireHostEvent(hostId, eventId);
        return EventResponse.from(e, gifts.countByEventId(eventId));
    }

    @Transactional
    public EventResponse update(long hostId, long eventId, EventRequest req) {
        Event e = events.findForUpdate(eventId).orElseThrow(() -> ApiException.notFound("Event not found"));
        if (!e.isHost(hostId)) {
            throw ApiException.forbidden("This event belongs to someone else");
        }
        if (isClosed(e)) {
            throw ApiException.conflict("REGISTRY_CLOSED", "This registry is closed");
        }
        uploads.requireOwnedIfLocal(hostId, req.coverUrl());
        apply(e, req);
        notifications.notifyEventGuests(hostId, eventId, "The host updated " + e.getTitle(), "मेज़बान ने " + e.getTitle() + " अपडेट किया");
        return EventResponse.from(e, gifts.countByEventId(eventId));
    }

    @Transactional
    public EventResponse publish(long hostId, long eventId) {
        Event e = events.findForUpdate(eventId).orElseThrow(() -> ApiException.notFound("Event not found"));
        if (!e.isHost(hostId)) {
            throw ApiException.forbidden("This event belongs to someone else");
        }
        if (isClosed(e)) {
            throw ApiException.conflict("REGISTRY_CLOSED", "This registry is closed");
        }
        long count = gifts.countByEventId(eventId);
        if (count == 0) {
            throw ApiException.badRequest("NO_GIFTS", "Add at least one gift before sharing your registry");
        }
        e.setStatus(EventStatus.PUBLISHED);
        return EventResponse.from(e, count);
    }

    @Transactional
    public EventResponse archive(long hostId, long eventId) {
        Event e = events.findForUpdate(eventId).orElseThrow(() -> ApiException.notFound("Event not found"));
        if (!e.isHost(hostId)) {
            throw ApiException.forbidden("This event belongs to someone else");
        }
        if (e.getStatus() == EventStatus.DELETED) throw ApiException.notFound("Event not found");
        if (e.getStatus() != EventStatus.ARCHIVED) {
            notifications.notifyEventGuests(hostId, eventId, "The host closed " + e.getTitle(), "मेज़बान ने " + e.getTitle() + " बंद किया");
            e.setStatus(EventStatus.ARCHIVED);
        }
        return EventResponse.from(e, gifts.countByEventId(eventId));
    }

    @Transactional
    public void delete(long hostId, long eventId) {
        Event e = events.findForUpdate(eventId).orElseThrow(() -> ApiException.notFound("Event not found"));
        if (!e.isHost(hostId)) throw ApiException.forbidden("This event belongs to someone else");
        if (e.getStatus() != EventStatus.DELETED && e.getStatus() != EventStatus.ARCHIVED)
            notifications.notifyEventGuests(hostId, eventId, "The host closed " + e.getTitle(), "मेज़बान ने " + e.getTitle() + " बंद किया");
        e.setStatus(EventStatus.DELETED);
    }

    @Transactional(readOnly = true)
    public ShareResponse share(long hostId, long eventId) {
        Event e = requireHostEvent(hostId, eventId);
        String link = props.share().baseUrl() + "/r/" + e.getCode();
        String text = "🎁 You're invited to " + e.getTitle() + "!\n"
                + "Pick a gift from our Shagun registry so nothing gets repeated.\n\n"
                + "Registry code: " + e.getCode() + "\n"
                + "Open the Shagun app → Join a registry → enter the code.\n" + link;
        return new ShareResponse(e.getCode(), link, "shagun://r/" + e.getCode(), text);
    }

    /** Must be called inside a transaction. Ownership check used by every host-only operation. */
    public Event requireHostEvent(long hostId, long eventId) {
        Event e = events.findById(eventId).orElseThrow(() -> ApiException.notFound("Event not found"));
        if (!e.isHost(hostId)) {
            throw ApiException.forbidden("This event belongs to someone else");
        }
        if (e.getStatus() == EventStatus.DELETED) throw ApiException.notFound("Event not found");
        return e;
    }

    /** Guest view access rule: host always; others only for published, link-shared registries. */
    public Event requireViewable(String code, long viewerId) {
        Event e = events.findByCode(code).orElseThrow(() -> ApiException.notFound("Registry not found"));
        if (isClosed(e) && (!e.isHost(viewerId) || e.getStatus() == EventStatus.DELETED)) {
            throw ApiException.conflict("REGISTRY_CLOSED", "This registry is closed");
        }
        if (!e.isHost(viewerId) && !e.isSharedWithGuests()) {
            throw ApiException.notFound("Registry not found");
        }
        return e;
    }

    public void assertViewable(Event e, long viewerId) {
        if (isClosed(e) && (!e.isHost(viewerId) || e.getStatus() == EventStatus.DELETED)) {
            throw ApiException.conflict("REGISTRY_CLOSED", "This registry is closed");
        }
        if (!e.isHost(viewerId) && !e.isSharedWithGuests()) {
            throw ApiException.notFound("Registry not found");
        }
    }

    /** Serialize new guest commitments with archive operations. */
    public Event requireViewableForCommitment(long eventId, long viewerId) {
        Event event = events.findForUpdate(eventId).orElseThrow(() -> ApiException.notFound("Registry not found"));
        assertViewable(event, viewerId);
        return event;
    }

    private static boolean isClosed(Event e) {
        return e.getStatus() == EventStatus.ARCHIVED || e.getStatus() == EventStatus.DELETED;
    }

    private void apply(Event e, EventRequest r) {
        e.setOccasion(r.occasion());
        e.setTitle(r.title().trim());
        e.setEventDate(r.eventDate());
        e.setCity(r.city().trim());
        e.setMessage(r.message() == null || r.message().isBlank() ? null : r.message().trim());
        e.setCoverUrl(r.coverUrl() == null || r.coverUrl().isBlank() ? null : r.coverUrl().trim());
        e.setVisibility(r.visibility() == null ? Visibility.ANYONE_WITH_LINK : r.visibility());
    }
}
