package com.shagun.registry;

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
        }
    }
}
