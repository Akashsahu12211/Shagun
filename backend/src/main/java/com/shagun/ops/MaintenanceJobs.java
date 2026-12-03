package com.shagun.ops;

import com.shagun.auth.OtpTokenRepository;
import com.shagun.auth.RefreshTokenRepository;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** Keeps the hot auth tables small. Safe to run on every instance (idempotent deletes). */
@Component
public class MaintenanceJobs {
    private static final Logger log = LoggerFactory.getLogger(MaintenanceJobs.class);

    private final OtpTokenRepository otps;
    private final RefreshTokenRepository refreshTokens;

    public MaintenanceJobs(OtpTokenRepository otps, RefreshTokenRepository refreshTokens) {
        this.otps = otps;
        this.refreshTokens = refreshTokens;
    }

    @Scheduled(cron = "0 30 3 * * *")
    @Transactional
    public void purgeExpiredAuthData() {
        int o = otps.deleteExpired(Instant.now().minus(1, ChronoUnit.DAYS));
        int r = refreshTokens.deleteExpired(Instant.now().minus(30, ChronoUnit.DAYS));
        log.info("Maintenance: removed {} old OTPs and {} old refresh tokens", o, r);
    }
}
