package com.shagun.registry;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import com.shagun.security.UserPrincipal;
import com.shagun.user.UserRepository;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
public class VisitService {
    private final EventVisitRepository visits;
    private final UserRepository users;

    public VisitService(EventVisitRepository visits, UserRepository users) {
        this.visits = visits;
        this.users = users;
    }

    /**
     * Runs in its own read-write transaction (the caller's transaction is read-only).
     * Must be called from ANOTHER bean so the Spring proxy applies; a duplicate visit raises a
     * DataAccessException which the caller ignores.
     */
    @Transactional(propagation = Propagation.REQUIRES_NEW)
    public void record(long eventId, long userId) {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !(authentication.getPrincipal() instanceof UserPrincipal principal) || principal.id() != userId) return;
        var user = users.findByIdForUpdate(userId).orElse(null);
        if (user == null || user.isDeleted() || user.getTokenVersion() != principal.tokenVersion()) return;
        if (!visits.existsByEventIdAndUserId(eventId, userId)) {
            visits.saveAndFlush(new EventVisit(eventId, userId));
        } else {
            Instant now = Instant.now();
            visits.touchIfStale(eventId, userId, now, now.minus(10, ChronoUnit.MINUTES));
        }
    }
}
