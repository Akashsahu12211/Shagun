package com.shagun.event;

import java.security.SecureRandom;
import java.text.Normalizer;
import java.util.Locale;
import java.util.function.Predicate;

/** Generates short, human-friendly, shareable registry codes such as "rahul-priya-7k2m". */
public final class EventCodeGenerator {
    private static final String ALPHABET = "abcdefghjkmnpqrstuvwxyz23456789";
    private static final SecureRandom RANDOM = new SecureRandom();

    private EventCodeGenerator() {}

    public static String slug(String title) {
        String ascii = Normalizer.normalize(title == null ? "" : title, Normalizer.Form.NFD)
                .replaceAll("[^\\p{ASCII}]", "")
                .toLowerCase(Locale.ROOT)
                .replaceAll("[^a-z0-9]+", "-")
                .replaceAll("^-+|-+$", "");
        if (ascii.isEmpty()) {
            return "event";
        }
        return ascii.length() > 24 ? ascii.substring(0, 24).replaceAll("-+$", "") : ascii;
    }

    public static String generate(String title, Predicate<String> exists) {
        String base = slug(title);
        for (int i = 0; i < 20; i++) {
            String code = base + "-" + randomSuffix(4 + (i > 10 ? 2 : 0));
            if (!exists.test(code)) {
                return code;
            }
        }
        return base + "-" + randomSuffix(10);
    }

    private static String randomSuffix(int len) {
        StringBuilder sb = new StringBuilder(len);
        for (int i = 0; i < len; i++) {
            sb.append(ALPHABET.charAt(RANDOM.nextInt(ALPHABET.length())));
        }
        return sb.toString();
    }
}
