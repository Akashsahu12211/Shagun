package com.shagun.auth;

import com.shagun.common.ApiException;
import com.shagun.common.PhoneNumbers;
import com.shagun.config.AppProperties;
import java.util.Arrays;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

/** Restricts use of a fixed OTP outside the development profile. */
@Component
public class BetaAccessGuard {
    private final boolean restricted;
    private final Set<String> allowed;

    public BetaAccessGuard(Environment environment, AppProperties props,
                           @Value("${BETA_ALLOWED_MOBILES:}") String configured) {
        Set<String> profiles = Set.of(environment.getActiveProfiles());
        if (profiles.contains("dev") && profiles.size() > 1) {
            throw new IllegalStateException("The dev profile cannot be combined with another profile");
        }
        String fixed = props.otp().devFixedCode();
        boolean staging = profiles.contains("staging");
        restricted = !profiles.contains("dev") && fixed != null && !fixed.isBlank();
        try {
            allowed = Arrays.stream(configured.split(","))
                    .map(String::trim).filter(s -> !s.isEmpty())
                    .map(PhoneNumbers::normalize).collect(Collectors.toUnmodifiableSet());
        } catch (ApiException ex) {
            throw new IllegalStateException("BETA_ALLOWED_MOBILES contains an invalid mobile number", ex);
        }
        if ((staging || restricted) && allowed.isEmpty()) {
            throw new IllegalStateException("BETA_ALLOWED_MOBILES is required for staging or fixed OTP outside dev");
        }
    }

    public void check(String normalizedMobile) {
        if (restricted && !allowed.contains(normalizedMobile)) {
            throw ApiException.forbidden("This app is in private beta");
        }
    }
}
