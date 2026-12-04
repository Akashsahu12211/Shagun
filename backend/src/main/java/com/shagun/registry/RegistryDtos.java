package com.shagun.registry;

import com.shagun.event.Occasion;
import com.shagun.gift.GiftDtos.GiftResponse;
import java.time.LocalDate;
import java.util.List;

public final class RegistryDtos {
    private RegistryDtos() {}

    public record RegistryResponse(Long eventId, String code, Occasion occasion, String title, LocalDate eventDate,
                                   String city, String message, String hostName, boolean host,
                                   List<GiftResponse> gifts, String coverUrl) {}
}
