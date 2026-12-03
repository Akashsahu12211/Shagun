package com.shagun.event;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface EventRepository extends JpaRepository<Event, Long> {
    Optional<Event> findByCode(String code);

    boolean existsByCode(String code);

    List<Event> findByHostIdOrderByCreatedAtDesc(Long hostId, Pageable pageable);

    @Query("select e from Event e join fetch e.host where e.id in :ids")
    List<Event> findAllWithHost(@Param("ids") Collection<Long> ids);
}
