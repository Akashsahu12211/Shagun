package com.shagun.registry;

import org.springframework.data.jpa.repository.JpaRepository;

public interface EventVisitRepository extends JpaRepository<EventVisit, Long> {
    boolean existsByEventIdAndUserId(Long eventId, Long userId);

    long countByEventId(Long eventId);
}
