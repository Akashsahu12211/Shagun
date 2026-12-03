package com.shagun.auth;

import com.shagun.common.ApiException;
import com.shagun.config.AppProperties;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class OtpService {
    private static final SecureRandom RANDOM = new SecureRandom();

    private final OtpTokenRepository repo;
    private final SmsSender sms;
    private final AppProperties props;
    private final BetaAccessGuard betaAccess;

    public OtpService(OtpTokenRepository repo, SmsSender sms, AppProperties props, BetaAccessGuard betaAccess) {
        this.repo = repo;
        this.sms = sms;
        this.props = props;
        this.betaAccess = betaAccess;
    }

    @Transactional
    public void request(String mobile) {
        betaAccess.check(mobile);
        Instant now = Instant.now();
        long recent = repo.countByMobileAndCreatedAtAfter(mobile, now.minus(1, ChronoUnit.HOURS));
        if (recent >= props.otp().maxRequestsPerHour()) {
            throw ApiException.tooMany("Too many OTP requests. Please try again after some time.");
        }
        repo.invalidateActive(mobile);
        String code = generateCode();
        repo.save(new OtpToken(mobile, hash(mobile, code), now.plus(props.otp().ttlMinutes(), ChronoUnit.MINUTES)));
        sms.send(mobile, "Your Shagun verification code is " + code + ". It is valid for "
                + props.otp().ttlMinutes() + " minutes. Do not share it with anyone.");
    }

    /** Failed attempts must be persisted, so an ApiException does not roll this transaction back. */
    @Transactional(noRollbackFor = ApiException.class)
    public void verify(String mobile, String code) {
        betaAccess.check(mobile);
        OtpToken token = repo.findFirstByMobileAndConsumedFalseOrderByCreatedAtDesc(mobile)
                .orElseThrow(() -> ApiException.badRequest("OTP_INVALID", "OTP expired. Please request a new one."));
        if (token.getExpiresAt().isBefore(Instant.now())) {
            token.setConsumed(true);
            throw ApiException.badRequest("OTP_EXPIRED", "OTP expired. Please request a new one.");
        }
        if (token.getAttempts() >= props.otp().maxAttempts()) {
            token.setConsumed(true);
            throw ApiException.tooMany("Too many wrong attempts. Please request a new OTP.");
        }
        token.incrementAttempts();
        boolean ok = MessageDigest.isEqual(
                token.getCodeHash().getBytes(StandardCharsets.UTF_8),
                hash(mobile, code).getBytes(StandardCharsets.UTF_8));
        if (!ok) {
            throw ApiException.badRequest("OTP_INVALID", "Incorrect OTP. Please try again.");
        }
        token.setConsumed(true);
    }

    private String generateCode() {
        String fixed = props.otp().devFixedCode();
        if (fixed != null && !fixed.isBlank()) {
            return fixed;
        }
        return String.format("%06d", RANDOM.nextInt(1_000_000));
    }

    private String hash(String mobile, String code) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] out = md.digest((mobile + ":" + code + ":" + props.jwt().secret()).getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(out);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
