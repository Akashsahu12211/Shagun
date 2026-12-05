package com.shagun.dashboard;

import com.shagun.activity.ActivityType;
import java.time.Instant;
import java.util.List;

public final class DashboardDtos {
    private DashboardDtos() {}

    public record ActivityDto(Long id, ActivityType type, String text, Instant createdAt,
                              String actorName, String giftTitle, Long amountInr) {}

    public record DashboardResponse(Long eventId, String title, String code, String status, long totalGifts,
                                    long giftsReserved, long guestsVisited, long groupFundInr,
                                    List<ActivityDto> recentActivity) {}

    /** One guest commitment (reservation or pledge) as seen by the host. */
    public record CommitmentDto(String kind, Long giftId, String giftTitle, String guestName, String guestMobile,
                                Long amountInr, String message, Instant createdAt) {}
}
