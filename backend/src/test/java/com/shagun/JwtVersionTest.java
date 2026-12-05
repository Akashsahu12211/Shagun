package com.shagun;

import static org.junit.jupiter.api.Assertions.*;

import com.shagun.config.AppProperties;
import com.shagun.security.JwtService;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.Date;
import org.junit.jupiter.api.Test;

class JwtVersionTest {
    private static final String SECRET = "test-secret-at-least-32-characters-long-for-jwt";
    private final JwtService jwt = new JwtService(new AppProperties(new AppProperties.Jwt(SECRET, 120, 90), null, null, null));

    @Test void legacyTokenUsesVersionZeroAndNewTokenCarriesVersion() {
        String legacy = Jwts.builder().subject("42").claim("mobile", "+919876543210")
                .expiration(Date.from(Instant.now().plusSeconds(60)))
                .signWith(Keys.hmacShaKeyFor(SECRET.getBytes(StandardCharsets.UTF_8))).compact();
        assertEquals(0, jwt.parse(legacy).orElseThrow().tokenVersion());
        assertEquals(7, jwt.parse(jwt.createAccessToken(42, "+919876543210", 7)).orElseThrow().tokenVersion());
    }
}
