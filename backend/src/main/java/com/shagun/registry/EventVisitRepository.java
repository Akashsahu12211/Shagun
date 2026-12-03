package com.shagun.registry;

import java.time.Instant;
import java.util.List;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface EventVisitRepository extends JpaRepository<EventVisit, Long> {
    boolean existsByEventIdAndUserId(Long eventId, Long userId);

    long countByEventId(Long eventId);

    List<EventVisit> findByUserIdOrderByUpdatedAtDesc(Long userId, Pageable pageable);

    /** Refreshes "last opened" at most once per threshold, so opening a registry stays a read in 99% of cases. */
    @Modifying
    @Query("update EventVisit v set v.updatedAt = :now where v.eventId = :eventId and v.userId = :userId and v.updatedAt < :threshold")
    int touchIfStale(@Param("eventId") Long eventId, @Param("userId") Long userId,
                     @Param("now") Instant now, @Param("threshold") Instant threshold);
}
