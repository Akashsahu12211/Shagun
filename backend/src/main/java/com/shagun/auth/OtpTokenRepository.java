package com.shagun.auth;

import java.time.Instant;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface OtpTokenRepository extends JpaRepository<OtpToken, Long> {

    long countByMobileAndCreatedAtAfter(String mobile, Instant since);

    Optional<OtpToken> findFirstByMobileAndConsumedFalseOrderByCreatedAtDesc(String mobile);

    @Modifying
    @Query("delete from OtpToken t where t.expiresAt < :cutoff")
    int deleteExpired(@Param("cutoff") Instant cutoff);

    @Modifying
    @Query("update OtpToken t set t.consumed = true where t.mobile = :mobile and t.consumed = false")
    int invalidateActive(@Param("mobile") String mobile);
}
