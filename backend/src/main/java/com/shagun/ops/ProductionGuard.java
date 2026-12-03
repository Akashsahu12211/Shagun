package com.shagun.ops;

import com.shagun.config.AppProperties;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/** Refuses to start in production with development defaults (known JWT secret, fixed OTP). */
@Configuration
@Profile("prod")
public class ProductionGuard {
    public ProductionGuard(AppProperties props) {
        String secret = props.jwt().secret();
        if (secret == null || secret.length() < 32 || secret.contains("dev-only")) {
            throw new IllegalStateException("Production requires a strong JWT_SECRET (32+ chars, not the development default)");
        }
        String fixed = props.otp().devFixedCode();
        if (fixed != null && !fixed.isBlank()) {
            throw new IllegalStateException("OTP_DEV_CODE must be empty in production");
        }
    }
}
