package com.shagun.common;

import java.util.List;

/** Shared page/size rules: default 50, hard cap 100, so one request can never pull an unbounded list. */
public final class Paging {
    public static final int DEFAULT_SIZE = 50;
    public static final int MAX_SIZE = 100;

    private Paging() {}

    public static int size(int requested) {
        if (requested < 1) {
            return DEFAULT_SIZE;
        }
        return Math.min(requested, MAX_SIZE);
    }

    public static int page(int requested) {
        return Math.max(0, requested);
    }

    public static <T> List<T> slice(List<T> all, int page, int size) {
        int s = size(size);
        long from = (long) page(page) * s;
        if (from >= all.size()) {
            return List.of();
        }
        return all.subList((int) from, (int) Math.min(all.size(), from + s));
    }
}
