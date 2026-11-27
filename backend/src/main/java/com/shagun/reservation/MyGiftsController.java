package com.shagun.reservation;

import com.shagun.reservation.MyGiftsService.MyGiftResponse;
import com.shagun.security.CurrentUser;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/gifts")
public class MyGiftsController {
    private final MyGiftsService service;

    public MyGiftsController(MyGiftsService service) {
        this.service = service;
    }

    @GetMapping
    public List<MyGiftResponse> list() {
        return service.list(CurrentUser.id());
    }
}
