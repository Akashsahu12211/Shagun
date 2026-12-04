package com.shagun.event;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.jpa.repository.Lock;
import jakarta.persistence.LockModeType;
import org.springframework.data.repository.query.Param;

public interface EventRepository extends JpaRepository<Event, Long> {
    boolean existsByCoverUrl(String coverUrl);
    Optional<Event> findByCode(String code);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select e from Event e where e.id = :id")
    Optional<Event> findForUpdate(@Param("id") long id);

    boolean existsByCode(String code);

    List<Event> findByHostIdAndStatusNotOrderByCreatedAtDesc(Long hostId, EventStatus status, Pageable pageable);

    @Query("select e from Event e join fetch e.host where e.id in :ids")
    List<Event> findAllWithHost(@Param("ids") Collection<Long> ids);
}
