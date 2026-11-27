package com.shagun.registry;

import com.shagun.gift.GiftDtos.GiftResponse;
import com.shagun.registry.RegistryDtos.RegistryResponse;
import com.shagun.security.CurrentUser;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/registries")
public class RegistryController {
    private final RegistryService service;

    public RegistryController(RegistryService service) {
        this.service = service;
    }

    @GetMapping("/{code}")
    public RegistryResponse open(@PathVariable String code) {
        return service.open(code, CurrentUser.id());
    }

    @GetMapping("/{code}/gifts/{giftId}")
    public GiftResponse gift(@PathVariable String code, @PathVariable long giftId) {
        return service.gift(code, giftId, CurrentUser.id());
    }
}
