package com.shagun.auth;

import com.shagun.common.ApiException;
import com.shagun.config.AppProperties;
import com.shagun.security.JwtService;
import com.shagun.user.User;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Base64;
import java.util.HexFormat;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class TokenService {
    public record Tokens(String accessToken, String refreshToken, long expiresInSeconds, User user) {}

    private static final SecureRandom RANDOM = new SecureRandom();

    private final JwtService jwt;
    private final RefreshTokenRepository repo;
    private final AppProperties props;

    public TokenService(JwtService jwt, RefreshTokenRepository repo, AppProperties props) {
        this.jwt = jwt;
        this.repo = repo;
        this.props = props;
    }

    @Transactional
    public Tokens issue(User user) {
        byte[] bytes = new byte[32];
        RANDOM.nextBytes(bytes);
        String refresh = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        repo.save(new RefreshToken(user, sha256(refresh), Instant.now().plus(props.jwt().refreshTtlDays(), ChronoUnit.DAYS)));
        return new Tokens(jwt.createAccessToken(user.getId(), user.getMobile()), refresh, jwt.accessTtlSeconds(), user);
    }

    /** Rotates a refresh token. Re-use of an already revoked token revokes every session of that user. */
    @Transactional(noRollbackFor = ApiException.class)
    public Tokens rotate(String rawRefreshToken) {
        RefreshToken stored = repo.findByTokenHash(sha256(rawRefreshToken))
                .orElseThrow(() -> ApiException.unauthorized("Session expired. Please log in again."));
        if (stored.isRevoked()) {
            repo.revokeAllForUser(stored.getUser().getId());
            throw ApiException.unauthorized("Session expired. Please log in again.");
        }
        if (stored.getExpiresAt().isBefore(Instant.now())) {
            throw ApiException.unauthorized("Session expired. Please log in again.");
        }
        stored.setRevoked(true);
        return issue(stored.getUser());
    }

    @Transactional
    public void revoke(String rawRefreshToken) {
        repo.findByTokenHash(sha256(rawRefreshToken)).ifPresent(t -> t.setRevoked(true));
    }

    private static String sha256(String value) {
        try {
            return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
