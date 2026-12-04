package com.shagun.upload;

import java.time.Instant;
import java.util.Optional;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import jakarta.persistence.LockModeType;

public interface UploadRepository extends JpaRepository<Upload, Long> {
    long countByUserIdAndCreatedAtGreaterThanEqual(long userId, Instant start);
    Optional<Upload> findByFilename(String filename);
    @Query("select u from Upload u where u.createdAt < :before "
            + "and not exists (select g.id from Gift g where g.imageUrl = concat('/files/', u.filename)) "
            + "and not exists (select e.id from Event e where e.coverUrl = concat('/files/', u.filename)) "
            + "order by u.createdAt")
    List<Upload> oldUnreferenced(@Param("before") Instant before, org.springframework.data.domain.Pageable pageable);
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from Upload u where u.filename = :filename")
    Optional<Upload> findByFilenameForUpdate(@Param("filename") String filename);
}
