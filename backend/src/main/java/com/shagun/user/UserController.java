package com.shagun.user;

import com.shagun.security.CurrentUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me")
public class UserController {
    private final UserService service;

    public UserController(UserService service) {
        this.service = service;
    }

    public record UpdateProfileRequest(
            @NotBlank(message = "Name is required")
            @Size(min = 2, max = 60, message = "Name must be 2-60 characters") String name) {}

    @GetMapping
    public UserDto me() {
        return service.me(CurrentUser.id());
    }

    @PutMapping
    public UserDto update(@Valid @RequestBody UpdateProfileRequest req) {
        return service.updateName(CurrentUser.id(), req.name());
    }
}
