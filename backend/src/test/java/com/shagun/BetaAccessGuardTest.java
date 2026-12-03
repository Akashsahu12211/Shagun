package com.shagun;

import com.shagun.auth.BetaAccessGuard;
import com.shagun.common.ApiException;
import com.shagun.config.AppProperties;
import com.shagun.ops.ProductionGuard;
import org.junit.jupiter.api.Test;
import org.springframework.mock.env.MockEnvironment;
import static org.junit.jupiter.api.Assertions.*;

class BetaAccessGuardTest {
    private AppProperties props(String fixed) {
        return new AppProperties(null, new AppProperties.Otp(5, 5, 6, fixed), null, null);
    }

    @Test void stagingRequiresValidAllowList() {
        MockEnvironment env = new MockEnvironment();
        env.setActiveProfiles("staging");
        assertThrows(IllegalStateException.class, () -> new BetaAccessGuard(env, props("123456"), ""));
        assertThrows(IllegalStateException.class, () -> new BetaAccessGuard(env, props("123456"), "invalid"));
        assertThrows(IllegalStateException.class, () -> new BetaAccessGuard(env, props(""), ""));
    }

    @Test void stagingAllowsNormalizedListedNumberAndRejectsOtherNumber() {
        MockEnvironment env = new MockEnvironment();
        env.setActiveProfiles("staging");
        BetaAccessGuard guard = new BetaAccessGuard(env, props("123456"), "9876543210, +919123456780");
        assertDoesNotThrow(() -> guard.check("+919876543210"));
        ApiException error = assertThrows(ApiException.class, () -> guard.check("+919999999999"));
        assertEquals(403, error.getStatus().value());
        assertEquals("This app is in private beta", error.getMessage());
    }

    @Test void fixedCodeOutsideDevRequiresListAndMixedDevProfilesAreRejected() {
        MockEnvironment env = new MockEnvironment();
        env.setActiveProfiles("custom");
        assertThrows(IllegalStateException.class, () -> new BetaAccessGuard(env, props("123456"), ""));
        env.setActiveProfiles("dev", "staging");
        assertThrows(IllegalStateException.class, () -> new BetaAccessGuard(env, props("123456"), "9876543210"));
    }

    @Test void ordinaryDevIsUnrestricted() {
        MockEnvironment env = new MockEnvironment();
        env.setActiveProfiles("dev");
        assertDoesNotThrow(() -> new BetaAccessGuard(env, props("123456"), "").check("+919999999999"));
    }

    @Test void productionStillRejectsFixedOtp() {
        AppProperties production = new AppProperties(
                new AppProperties.Jwt("a-secure-test-secret-with-more-than-32-characters", 120, 90),
                new AppProperties.Otp(5, 5, 6, "123456"), null, null);
        assertThrows(IllegalStateException.class, () -> new ProductionGuard(production));
    }
}
