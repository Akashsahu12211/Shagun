package com.shagun;

import com.shagun.config.AppProperties;
import com.shagun.ops.ProductionGuard;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;

import static org.assertj.core.api.Assertions.assertThat;

class ProductionGuardContextTest {
    @Test void productionContextRejectsFixedOtpEvenWithStrongSecret() {
        AppProperties props = new AppProperties(
                new AppProperties.Jwt("a-secure-test-secret-with-more-than-32-characters", 120, 90),
                new AppProperties.Otp(5, 5, 6, "123456"), null, null);
        new ApplicationContextRunner()
                .withPropertyValues("spring.profiles.active=prod")
                .withBean(AppProperties.class, () -> props)
                .withUserConfiguration(ProductionGuard.class)
                .run(context -> assertThat(context).hasFailed()
                        .getFailure().hasRootCauseMessage("OTP_DEV_CODE must be empty in production"));
    }
}
