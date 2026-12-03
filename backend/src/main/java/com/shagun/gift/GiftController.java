package com.shagun.gift;

import com.shagun.gift.GiftDtos.BulkGiftRequest;
import com.shagun.gift.GiftDtos.GiftRequest;
import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.security.CurrentUser;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/events/{eventId}/gifts")
public class GiftController {
    private final GiftService service;

    public GiftController(GiftService service) {
        this.service = service;
    }

    @GetMapping
    public List<GiftResponse> list(@PathVariable long eventId) {
        return service.list(CurrentUser.id(), eventId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public List<GiftResponse> add(@PathVariable long eventId, @Valid @RequestBody BulkGiftRequest req) {
        return service.addAll(CurrentUser.id(), eventId, req.gifts());
    }

    @PutMapping("/{giftId}")
    public GiftResponse update(@PathVariable long eventId, @PathVariable long giftId, @Valid @RequestBody GiftRequest req) {
        return service.update(CurrentUser.id(), eventId, giftId, req);
    }

    @DeleteMapping("/{giftId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable long eventId, @PathVariable long giftId) {
        service.delete(CurrentUser.id(), eventId, giftId);
    }

    public record ReceivedRequest(@jakarta.validation.constraints.NotNull Boolean received) {}

    @PutMapping("/{giftId}/received")
    public GiftResponse setReceived(@PathVariable long eventId, @PathVariable long giftId,
                                    @Valid @RequestBody ReceivedRequest request) {
        return service.setReceived(CurrentUser.id(), eventId, giftId, request.received());
    }
}
