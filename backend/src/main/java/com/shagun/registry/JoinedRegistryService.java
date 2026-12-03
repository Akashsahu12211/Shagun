package com.shagun.registry;

import com.shagun.common.Paging;
import com.shagun.contribution.Contribution;
import com.shagun.contribution.ContributionRepository;
import com.shagun.event.Event;
import com.shagun.event.EventRepository;
import com.shagun.event.Occasion;
import com.shagun.gift.GiftRepository;
import com.shagun.reservation.Reservation;
import com.shagun.reservation.ReservationRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** "Registries I opened or picked gifts in": lets a guest come back to any registry without retyping the code. */
@Service
public class JoinedRegistryService {
    public record JoinedRegistryDto(String code, Occasion occasion, String title, LocalDate eventDate, String city,
                                    String hostName, long giftCount, int myReservations, int myPledges,
                                    Instant lastActivityAt) {}

    private static final int MAX_TRACKED = 200;

    private final EventVisitRepository visits;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final EventRepository events;
    private final GiftRepository gifts;

    public JoinedRegistryService(EventVisitRepository visits, ReservationRepository reservations,
                                 ContributionRepository contributions, EventRepository events, GiftRepository gifts) {
        this.visits = visits;
        this.reservations = reservations;
        this.contributions = contributions;
        this.events = events;
        this.gifts = gifts;
    }

    @Transactional(readOnly = true)
    public List<JoinedRegistryDto> list(long userId, int page, int size) {
        Map<Long, Instant> lastAt = new HashMap<>();
        Map<Long, Integer> reserved = new HashMap<>();
        Map<Long, Integer> pledged = new HashMap<>();

        for (EventVisit v : visits.findByUserIdOrderByUpdatedAtDesc(userId, PageRequest.of(0, MAX_TRACKED))) {
            lastAt.merge(v.getEventId(), v.getUpdatedAt(), JoinedRegistryService::later);
        }
        for (Reservation r : reservations.activeForUser(userId)) {
            Long eventId = r.getGift().getEvent().getId();
            reserved.merge(eventId, 1, Integer::sum);
            lastAt.merge(eventId, r.getCreatedAt(), JoinedRegistryService::later);
        }
        for (Contribution c : contributions.activeForUser(userId)) {
            Long eventId = c.getGift().getEvent().getId();
            pledged.merge(eventId, 1, Integer::sum);
            lastAt.merge(eventId, c.getCreatedAt(), JoinedRegistryService::later);
        }
        if (lastAt.isEmpty()) {
            return List.of();
        }

        List<Map.Entry<Long, Instant>> ordered = new ArrayList<>(lastAt.entrySet());
        ordered.sort(Map.Entry.<Long, Instant>comparingByValue(Comparator.reverseOrder()));
        List<Long> pageIds = Paging.slice(ordered, page, size).stream().map(Map.Entry::getKey).toList();
        if (pageIds.isEmpty()) {
            return List.of();
        }

        Map<Long, Event> byId = new HashMap<>();
        events.findAllWithHost(pageIds).forEach(e -> byId.put(e.getId(), e));
        Map<Long, Long> counts = new HashMap<>();
        for (Object[] row : gifts.countByEventIds(pageIds)) {
            counts.put((Long) row[0], (Long) row[1]);
        }

        List<JoinedRegistryDto> out = new ArrayList<>();
        for (Long id : pageIds) {
            Event e = byId.get(id);
            if (e == null || e.isHost(userId) || !e.isSharedWithGuests()) {
                continue;
            }
            out.add(new JoinedRegistryDto(e.getCode(), e.getOccasion(), e.getTitle(), e.getEventDate(), e.getCity(),
                    e.getHost().displayName(), counts.getOrDefault(id, 0L), reserved.getOrDefault(id, 0),
                    pledged.getOrDefault(id, 0), lastAt.get(id)));
        }
        return out;
    }

    private static Instant later(Instant a, Instant b) {
        return a.isAfter(b) ? a : b;
    }
}
