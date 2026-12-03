package com.shagun.web;

import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.function.LongSupplier;

/** Thread-safe fixed-window counter per key. Cheap, allocation-light and good enough per instance. */
public final class FixedWindowRateLimiter {
    private static final int EVICT_THRESHOLD = 50_000;

    private static final class Window {
        final long start;
        final AtomicInteger count = new AtomicInteger();

        Window(long start) {
            this.start = start;
        }
    }

    private final int limit;
    private final long windowMillis;
    private final LongSupplier clock;
    private final ConcurrentHashMap<String, Window> windows = new ConcurrentHashMap<>();

    public FixedWindowRateLimiter(int limit, long windowMillis) {
        this(limit, windowMillis, System::currentTimeMillis);
    }

    public FixedWindowRateLimiter(int limit, long windowMillis, LongSupplier clock) {
        this.limit = limit;
        this.windowMillis = windowMillis;
        this.clock = clock;
    }

    /** @return true when the request is allowed. */
    public boolean tryAcquire(String key) {
        long now = clock.getAsLong();
        if (windows.size() > EVICT_THRESHOLD) {
            evictExpired(now);
        }
        Window w = windows.compute(key, (k, cur) -> cur == null || now - cur.start >= windowMillis ? new Window(now) : cur);
        return w.count.incrementAndGet() <= limit;
    }

    public long retryAfterSeconds(String key) {
        Window w = windows.get(key);
        if (w == null) {
            return 1;
        }
        long remaining = windowMillis - (clock.getAsLong() - w.start);
        return Math.max(1, (remaining + 999) / 1000);
    }

    public int trackedKeys() {
        return windows.size();
    }

    private void evictExpired(long now) {
        windows.entrySet().removeIf(e -> now - e.getValue().start >= windowMillis);
    }
}
