package com.shagun.gift;

import jakarta.persistence.LockModeType;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface GiftRepository extends JpaRepository<Gift, Long> {
    List<Gift> findByEventId(Long eventId);

    long countByEventId(Long eventId);
    boolean existsByImageUrl(String imageUrl);

    /** Rows of [eventId, giftCount] for many events in one query (avoids N+1 on list screens). */
    @Query("select g.event.id, count(g) from Gift g where g.event.id in :ids group by g.event.id")
    List<Object[]> countByEventIds(@Param("ids") Collection<Long> ids);

    /** Row lock used by reserve / contribute / cancel so concurrent guests cannot oversell a gift. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select g from Gift g where g.id = :id")
    Optional<Gift> findByIdForUpdate(@Param("id") Long id);
}
