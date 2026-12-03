package com.shagun.registry;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
public class VisitService {
    private final EventVisitRepository visits;

    public VisitService(EventVisitRepository visits) {
        this.visits = visits;
    }

    /**
     * Runs in its own read-write transaction (the caller's transaction is read-only).
     * Must be called from ANOTHER bean so the Spring proxy applies; a duplicate visit raises a
     * DataAccessException which the caller ignores.
     */
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void record(long eventId, long userId) {
        if (!visits.existsByEventIdAndUserId(eventId, userId)) {
            visits.saveAndFlush(new EventVisit(eventId, userId));
        } else {
            Instant now = Instant.now();
            visits.touchIfStale(eventId, userId, now, now.minus(10, ChronoUnit.MINUTES));
        }
    }
}
