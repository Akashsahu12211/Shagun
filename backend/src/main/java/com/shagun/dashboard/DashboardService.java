package com.shagun.dashboard;

import com.shagun.activity.ActivityRepository;
import com.shagun.common.Paging;
import com.shagun.activity.ActivityService;
import com.shagun.contribution.ContributionRepository;
import com.shagun.dashboard.DashboardDtos.ActivityDto;
import com.shagun.dashboard.DashboardDtos.CommitmentDto;
import com.shagun.dashboard.DashboardDtos.DashboardResponse;
import com.shagun.event.Event;
import com.shagun.event.EventService;
import com.shagun.gift.GiftRepository;
import com.shagun.registry.EventVisitRepository;
import com.shagun.reservation.ReservationRepository;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class DashboardService {
    private final EventService eventService;
    private final GiftRepository gifts;
    private final ReservationRepository reservations;
    private final ContributionRepository contributions;
    private final EventVisitRepository visits;
    private final ActivityRepository activities;

    public DashboardService(EventService eventService, GiftRepository gifts, ReservationRepository reservations,
                            ContributionRepository contributions, EventVisitRepository visits,
                            ActivityRepository activities) {
        this.eventService = eventService;
        this.gifts = gifts;
        this.reservations = reservations;
        this.contributions = contributions;
        this.visits = visits;
        this.activities = activities;
    }

    @Transactional(readOnly = true)
    public DashboardResponse dashboard(long hostId, long eventId) {
        Event e = eventService.requireHostEvent(hostId, eventId);
        List<ActivityDto> recent = activities.findTop20ByEventIdOrderByCreatedAtDescIdDesc(eventId).stream()
                .map(a -> new ActivityDto(a.getId(), a.getType(), ActivityService.describe(a), a.getCreatedAt(),
                        a.getActorName(), a.getGiftTitle(), a.getAmountInr()))
                .toList();
        return new DashboardResponse(e.getId(), e.getTitle(), e.getCode(), e.getStatus().name(),
                gifts.countByEventId(eventId), reservations.countActiveByEvent(eventId),
                visits.countByEventId(eventId), contributions.sumActiveByEvent(eventId), recent);
    }

    @Transactional(readOnly = true)
    public List<CommitmentDto> commitments(long hostId, long eventId, int page, int size) {
        eventService.requireHostEvent(hostId, eventId);
        List<CommitmentDto> out = new ArrayList<>();
        reservations.activeWithUserByEvent(eventId).forEach(r -> out.add(new CommitmentDto("RESERVED",
                r.getGift().getId(), r.getGift().getTitle(), r.getUser().displayName(), r.getUser().getMobile() == null ? "" : r.getUser().getMobile(),
                null, r.getMessage(), r.getCreatedAt())));
        contributions.activeWithUserByEvent(eventId).forEach(c -> out.add(new CommitmentDto("PLEDGED",
                c.getGift().getId(), c.getGift().getTitle(), c.getUser().displayName(), c.getUser().getMobile() == null ? "" : c.getUser().getMobile(),
                c.getAmountInr(), c.getMessage(), c.getCreatedAt())));
        out.sort(Comparator.comparing(CommitmentDto::createdAt).reversed());
        return Paging.slice(out, page, size);
    }
}
