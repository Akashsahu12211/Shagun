package com.shagun.web;

import com.shagun.config.AppProperties;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Protects the API from abuse: login endpoints get a much stricter budget than the rest.
 * Behind a load balancer set server.forward-headers-strategy=native so the client IP is the real one.
 * For several API instances move the counters to Redis (the limiter is a small, replaceable class).
 */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)
@ConditionalOnProperty(prefix = "app.rate-limit", name = "enabled", havingValue = "true")
public class RateLimitFilter extends OncePerRequestFilter {
    private final FixedWindowRateLimiter general;
    private final FixedWindowRateLimiter auth;

    public RateLimitFilter(AppProperties props) {
        this.general = new FixedWindowRateLimiter(props.rateLimit().generalPerMinute(), 60_000);
        this.auth = new FixedWindowRateLimiter(props.rateLimit().authPerMinute(), 60_000);
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return !request.getRequestURI().startsWith("/api/v1/");
    }

    @Override
    protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, FilterChain chain)
            throws ServletException, IOException {
        boolean isAuth = req.getRequestURI().startsWith("/api/v1/auth/");
        FixedWindowRateLimiter limiter = isAuth ? auth : general;
        String key = req.getRemoteAddr();
        if (!limiter.tryAcquire(key)) {
            res.setStatus(429);
            res.setHeader("Retry-After", String.valueOf(limiter.retryAfterSeconds(key)));
            res.setContentType(MediaType.APPLICATION_JSON_VALUE);
            res.getWriter().write("{\"status\":429,\"code\":\"TOO_MANY_REQUESTS\",\"message\":\"Too many requests. Please slow down.\"}");
            return;
        }
        chain.doFilter(req, res);
    }
}
