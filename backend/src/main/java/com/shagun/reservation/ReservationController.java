package com.shagun.reservation;

import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.security.CurrentUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/gifts/{giftId}/reservations")
public class ReservationController {
    private final ReservationService service;

    public ReservationController(ReservationService service) {
        this.service = service;
    }

    public record ReserveRequest(@Size(max = 300, message = "Message must be within 300 characters") String message) {}

    @PostMapping
    public GiftResponse reserve(@PathVariable long giftId, @Valid @RequestBody(required = false) ReserveRequest req) {
        return service.reserve(CurrentUser.id(), giftId, req == null ? null : req.message());
    }

    @DeleteMapping
    public GiftResponse cancel(@PathVariable long giftId) {
        return service.cancel(CurrentUser.id(), giftId);
    }
}
