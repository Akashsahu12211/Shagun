package com.shagun.event;

import jakarta.validation.constraints.FutureOrPresent;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;

public final class EventDtos {
    private EventDtos() {}

    public record EventRequest(
            @NotNull(message = "Choose an occasion") Occasion occasion,
            @NotBlank(message = "Event name is required") @Size(max = 150, message = "Event name is too long") String title,
            @NotNull(message = "Event date is required") @FutureOrPresent(message = "Event date can't be in the past") LocalDate eventDate,
            @NotBlank(message = "City is required") @Size(max = 80, message = "City name is too long") String city,
            @Size(max = 200, message = "Message must be within 200 characters") String message,
            Visibility visibility,
            @Size(max = 1000) String coverUrl) {}

    public record EventResponse(Long id, String code, Occasion occasion, String title, LocalDate eventDate, String city,
                                String message, Visibility visibility, EventStatus status, String hostName,
                                long giftCount, String coverUrl) {
        public static EventResponse from(Event e, long giftCount) {
            return new EventResponse(e.getId(), e.getCode(), e.getOccasion(), e.getTitle(), e.getEventDate(), e.getCity(),
                    e.getMessage(), e.getVisibility(), e.getStatus(), e.getHost().displayName(), giftCount, e.getCoverUrl());
        }
    }

    public record ShareResponse(String code, String link, String qrData, String message) {}
}
