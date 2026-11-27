package com.shagun;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.shagun.gift.GiftStatus;
import com.shagun.gift.GiftStatusCalculator;
import org.junit.jupiter.api.Test;

class GiftStatusCalculatorTest {
    @Test
    void availableWhenNothingHappened() {
        assertEquals(GiftStatus.AVAILABLE, GiftStatusCalculator.status(1, 35000, 0, 0));
    }

    @Test
    void reservedWhenQuantityIsCovered() {
        assertEquals(GiftStatus.RESERVED, GiftStatusCalculator.status(1, 35000, 1, 0));
        assertEquals(GiftStatus.AVAILABLE, GiftStatusCalculator.status(2, 5000, 1, 0));
        assertEquals(GiftStatus.RESERVED, GiftStatusCalculator.status(2, 5000, 2, 0));
    }

    @Test
    void fundingThenFunded() {
        assertEquals(GiftStatus.FUNDING, GiftStatusCalculator.status(1, 35000, 0, 24500));
        assertEquals(GiftStatus.FUNDED, GiftStatusCalculator.status(1, 35000, 0, 35000));
    }

    @Test
    void fundedPercentIsCapped() {
        assertEquals(70, GiftStatusCalculator.fundedPercent(35000, 24500));
        assertEquals(100, GiftStatusCalculator.fundedPercent(1000, 5000));
        assertEquals(0, GiftStatusCalculator.fundedPercent(1000, 0));
    }
}
