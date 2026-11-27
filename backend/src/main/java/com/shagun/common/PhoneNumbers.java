package com.shagun.common;

import java.util.regex.Pattern;

public final class PhoneNumbers {
    private static final Pattern INDIAN_MOBILE = Pattern.compile("^[6-9]\\d{9}$");

    private PhoneNumbers() {}

    /** Accepts 9876543210, +919876543210, 919876543210, 09876543210 and returns +919876543210. */
    public static String normalize(String raw) {
        if (raw == null) {
            throw invalid();
        }
        String d = raw.replaceAll("[\\s-]", "");
        if (d.startsWith("+91")) {
            d = d.substring(3);
        } else if (d.startsWith("91") && d.length() == 12) {
            d = d.substring(2);
        } else if (d.startsWith("0") && d.length() == 11) {
            d = d.substring(1);
        }
        if (!INDIAN_MOBILE.matcher(d).matches()) {
            throw invalid();
        }
        return "+91" + d;
    }

    private static ApiException invalid() {
        return ApiException.badRequest("INVALID_MOBILE", "Enter a valid 10-digit Indian mobile number");
    }
}
