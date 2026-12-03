package com.shagun.reservation;

import com.shagun.reservation.MyGiftsService.MyGiftResponse;
import com.shagun.security.CurrentUser;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/gifts")
public class MyGiftsController {
    private final MyGiftsService service;

    public MyGiftsController(MyGiftsService service) {
        this.service = service;
    }

    @GetMapping
    public List<MyGiftResponse> list(@RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "50") int size) {
        return service.list(CurrentUser.id(), page, size);
    }
}
