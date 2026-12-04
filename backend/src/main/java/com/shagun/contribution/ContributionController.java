package com.shagun.contribution;

import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.security.CurrentUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/gifts/{giftId}/contributions")
public class ContributionController {
    private final ContributionService service;

    public ContributionController(ContributionService service) {
        this.service = service;
    }

    public record ContributeRequest(
            @NotNull(message = "Enter an amount") @Min(value = 1, message = "Enter a valid amount")
            @Max(value = 10_000_000, message = "Amount is too high") Long amountInr,
            @Size(max = 300, message = "Message must be within 300 characters") String message) {}
    public record MessageRequest(@Size(max = 300, message = "Message must be within 300 characters") String message) {}

    @GetMapping("/message")
    public MessageRequest message(@PathVariable long giftId) {
        return new MessageRequest(service.getMessage(CurrentUser.id(), giftId));
    }

    @PostMapping
    public GiftResponse contribute(@PathVariable long giftId, @Valid @RequestBody ContributeRequest req) {
        return service.contribute(CurrentUser.id(), giftId, req.amountInr(), req.message());
    }

    @DeleteMapping
    public GiftResponse cancel(@PathVariable long giftId) {
        return service.cancel(CurrentUser.id(), giftId);
    }

    @PutMapping("/message")
    public GiftResponse updateMessage(@PathVariable long giftId, @Valid @RequestBody MessageRequest req) {
        return service.updateMessage(CurrentUser.id(), giftId, req.message());
    }
}
