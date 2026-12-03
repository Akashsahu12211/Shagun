package com.shagun.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app")
public record AppProperties(Jwt jwt, Otp otp, Share share, RateLimit rateLimit) {

    public record Jwt(String secret, long accessTtlMinutes, long refreshTtlDays) {}

    public record Otp(long ttlMinutes, int maxAttempts, int maxRequestsPerHour, String devFixedCode) {}

    public record Share(String baseUrl) {}

    /** Per-client request limits (per IP, per minute). Disabled in dev so the test suites can run at full speed. */
    public record RateLimit(boolean enabled, int generalPerMinute, int authPerMinute) {}
}
