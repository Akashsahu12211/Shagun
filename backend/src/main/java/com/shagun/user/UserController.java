package com.shagun.user;

import com.shagun.security.CurrentUser;
import com.shagun.auth.TokenService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.http.HttpStatus;

@RestController
@RequestMapping("/api/v1/me")
public class UserController {
    private final UserService service;
    private final TokenService tokens;

    public UserController(UserService service, TokenService tokens) {
        this.service = service;
        this.tokens = tokens;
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

    @PostMapping("/logout-all")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logoutAll() { tokens.revokeAll(CurrentUser.id()); }
}
