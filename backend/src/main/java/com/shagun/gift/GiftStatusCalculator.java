package com.shagun.gift;

/** Pure business rules for gift state, kept free of persistence so they are trivially testable. */
public final class GiftStatusCalculator {
    private GiftStatusCalculator() {}

    public static GiftStatus status(int quantity, long priceInr, int activeReservations, long pledgedInr) {
        if (activeReservations >= quantity) {
            return GiftStatus.RESERVED;
        }
        if (pledgedInr > 0) {
            return pledgedInr >= priceInr ? GiftStatus.FUNDED : GiftStatus.FUNDING;
        }
        return GiftStatus.AVAILABLE;
    }

    public static int fundedPercent(long priceInr, long pledgedInr) {
        if (priceInr <= 0 || pledgedInr <= 0) {
            return 0;
        }
        return (int) Math.min(100, Math.round(pledgedInr * 100.0 / priceInr));
    }
}
