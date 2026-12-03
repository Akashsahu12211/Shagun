package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.shagun.web.FixedWindowRateLimiter;
import java.util.concurrent.atomic.AtomicLong;
import org.junit.jupiter.api.Test;

class FixedWindowRateLimiterTest {
    @Test
    void allowsUpToTheLimitThenBlocks() {
        AtomicLong now = new AtomicLong(1_000);
        FixedWindowRateLimiter limiter = new FixedWindowRateLimiter(3, 60_000, now::get);
        assertTrue(limiter.tryAcquire("1.2.3.4"));
        assertTrue(limiter.tryAcquire("1.2.3.4"));
        assertTrue(limiter.tryAcquire("1.2.3.4"));
        assertFalse(limiter.tryAcquire("1.2.3.4"));
        assertTrue(limiter.tryAcquire("5.6.7.8"), "other clients are not affected");
    }

    @Test
    void windowResetsAfterItExpires() {
        AtomicLong now = new AtomicLong(0);
        FixedWindowRateLimiter limiter = new FixedWindowRateLimiter(1, 60_000, now::get);
        assertTrue(limiter.tryAcquire("a"));
        assertFalse(limiter.tryAcquire("a"));
        now.set(60_001);
        assertTrue(limiter.tryAcquire("a"));
    }

    @Test
    void retryAfterReflectsRemainingWindow() {
        AtomicLong now = new AtomicLong(0);
        FixedWindowRateLimiter limiter = new FixedWindowRateLimiter(1, 60_000, now::get);
        limiter.tryAcquire("a");
        now.set(15_000);
        assertEquals(45, limiter.retryAfterSeconds("a"));
    }

    @Test
    void survivesConcurrentUse() throws Exception {
        FixedWindowRateLimiter limiter = new FixedWindowRateLimiter(100, 60_000);
        java.util.concurrent.atomic.AtomicInteger allowed = new java.util.concurrent.atomic.AtomicInteger();
        Thread[] threads = new Thread[8];
        for (int t = 0; t < threads.length; t++) {
            threads[t] = new Thread(() -> {
                for (int i = 0; i < 50; i++) {
                    if (limiter.tryAcquire("same")) {
                        allowed.incrementAndGet();
                    }
                }
            });
            threads[t].start();
        }
        for (Thread t : threads) {
            t.join();
        }
        assertEquals(100, allowed.get());
    }
}
