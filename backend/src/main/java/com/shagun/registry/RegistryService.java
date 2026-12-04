package com.shagun.registry;

import com.shagun.common.ApiException;
import com.shagun.event.Event;
import com.shagun.event.EventService;
import com.shagun.gift.Gift;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.gift.GiftRepository;
import com.shagun.gift.GiftViewAssembler;
import com.shagun.registry.RegistryDtos.RegistryResponse;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Guest-facing read side: open a registry by its share code. */
@Service
public class RegistryService {
    private final EventService eventService;
    private final GiftRepository gifts;
    private final GiftViewAssembler assembler;
    private final VisitService visits;

    public RegistryService(EventService eventService, GiftRepository gifts, GiftViewAssembler assembler,
                           VisitService visits) {
        this.eventService = eventService;
        this.gifts = gifts;
        this.assembler = assembler;
        this.visits = visits;
    }

    @Transactional(readOnly = true)
    public RegistryResponse open(String code, long viewerId) {
        Event e = eventService.requireViewable(code.trim().toLowerCase(), viewerId);
        boolean host = e.isHost(viewerId);
        if (!host) {
            recordVisit(e.getId(), viewerId);
        }
        return new RegistryResponse(e.getId(), e.getCode(), e.getOccasion(), e.getTitle(), e.getEventDate(), e.getCity(),
                e.getMessage(), e.getHost().displayName(), host,
                assembler.forEvent(e.getId(), gifts.findByEventId(e.getId()), viewerId), e.getCoverUrl());
    }

    /** Visit tracking is best effort and must never break opening a registry. */
    private void recordVisit(long eventId, long viewerId) {
        try {
            visits.record(eventId, viewerId);
        } catch (RuntimeException ignored) {
            // duplicate visit (race) or transient problem: not important for the guest
        }
    }

    @Transactional(readOnly = true)
    public GiftResponse gift(String code, long giftId, long viewerId) {
        Event e = eventService.requireViewable(code.trim().toLowerCase(), viewerId);
        Gift g = gifts.findById(giftId).orElseThrow(() -> ApiException.notFound("Gift not found"));
        if (!g.getEvent().getId().equals(e.getId())) {
            throw ApiException.notFound("Gift not found");
        }
        return assembler.one(g, viewerId);
    }
}
