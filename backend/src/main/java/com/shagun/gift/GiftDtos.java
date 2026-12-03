package com.shagun.gift;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.util.List;

public final class GiftDtos {
    private GiftDtos() {}

    public record GiftRequest(
            @NotBlank(message = "Gift name is required") @Size(max = 150, message = "Gift name is too long") String title,
            @NotNull(message = "Choose a category") Category category,
            @NotNull(message = "Choose a priority") Priority priority,
            @NotNull(message = "Price is required") @Min(value = 1, message = "Price must be at least ₹1")
            @Max(value = 10_000_000, message = "Price is too high") Long priceInr,
            @Min(value = 1, message = "Quantity must be at least 1") @Max(value = 20, message = "Quantity can be at most 20") Integer quantity,
            @Size(max = 60) String storeName,
            @Size(max = 1000) @Pattern(regexp = "^$|^https?://.+", message = "Product link must start with http:// or https://") String productUrl,
            @Size(max = 1000) String imageUrl,
            @Size(max = 16) String emoji,
            @Size(max = 300, message = "Note must be within 300 characters") String hostNote,
            Boolean allowContributions) {}

    public record BulkGiftRequest(@NotEmpty(message = "Select at least one gift") @Size(max = 50) List<@Valid GiftRequest> gifts) {}

    public record GiftResponse(
            Long id, String title, Category category, Priority priority, long priceInr, int quantity,
            String storeName, String productUrl, String imageUrl, String emoji, String hostNote,
            boolean allowContributions, GiftStatus status, int reservedCount, long pledgedInr,
            int contributorCount, int fundedPercent, boolean reservedByMe, Long myPledgeInr, boolean received) {}
}
