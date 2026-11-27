package com.shagun.auth;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {
    private final AuthService service;

    public AuthController(AuthService service) {
        this.service = service;
    }

    public record OtpRequest(@NotBlank(message = "Mobile number is required") String mobile) {}

    public record VerifyOtpRequest(
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "OTP is required")
            @Pattern(regexp = "^\\d{6}$", message = "OTP must be 6 digits") String otp) {}

    public record RefreshRequest(@NotBlank String refreshToken) {}

    @PostMapping("/otp/request")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void requestOtp(@Valid @RequestBody OtpRequest req) {
        service.requestOtp(req.mobile());
    }

    @PostMapping("/otp/verify")
    public AuthService.AuthResponse verify(@Valid @RequestBody VerifyOtpRequest req) {
        return service.verifyOtp(req.mobile(), req.otp());
    }

    @PostMapping("/refresh")
    public AuthService.AuthResponse refresh(@Valid @RequestBody RefreshRequest req) {
        return service.refresh(req.refreshToken());
    }

    @PostMapping("/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logout(@Valid @RequestBody RefreshRequest req) {
        service.logout(req.refreshToken());
    }
}
