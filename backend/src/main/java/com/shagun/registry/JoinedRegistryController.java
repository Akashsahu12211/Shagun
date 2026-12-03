package com.shagun.registry;

import com.shagun.registry.JoinedRegistryService.JoinedRegistryDto;
import com.shagun.security.CurrentUser;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me/registries")
public class JoinedRegistryController {
    private final JoinedRegistryService service;

    public JoinedRegistryController(JoinedRegistryService service) {
        this.service = service;
    }

    @GetMapping
    public List<JoinedRegistryDto> list(@RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "50") int size) {
        return service.list(CurrentUser.id(), page, size);
    }
}
