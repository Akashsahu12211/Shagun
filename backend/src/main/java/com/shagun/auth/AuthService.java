package com.shagun.auth;

import com.shagun.common.PhoneNumbers;
import com.shagun.user.User;
import com.shagun.user.UserDto;
import com.shagun.user.UserRepository;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

/**
 * Deliberately not @Transactional: OTP attempt counters must be committed even when verification fails,
 * and every collaborator manages its own transaction.
 */
@Service
public class AuthService {
    public record AuthResponse(String accessToken, String refreshToken, long expiresInSeconds, UserDto user) {}

    private final OtpService otpService;
    private final TokenService tokenService;
    private final UserRepository users;

    public AuthService(OtpService otpService, TokenService tokenService, UserRepository users) {
        this.otpService = otpService;
        this.tokenService = tokenService;
        this.users = users;
    }

    public void requestOtp(String rawMobile) {
        otpService.request(PhoneNumbers.normalize(rawMobile));
    }

    public AuthResponse verifyOtp(String rawMobile, String otp) {
        String mobile = PhoneNumbers.normalize(rawMobile);
        otpService.verify(mobile, otp);
        User user = findOrCreate(mobile);
        return toResponse(tokenService.issue(user));
    }

    public AuthResponse refresh(String refreshToken) {
        return toResponse(tokenService.rotate(refreshToken));
    }

    public void logout(String refreshToken) {
        tokenService.revoke(refreshToken);
    }

    private User findOrCreate(String mobile) {
        return users.findByMobile(mobile).orElseGet(() -> {
            try {
                return users.save(new User(mobile));
            } catch (DataIntegrityViolationException race) {
                return users.findByMobile(mobile).orElseThrow(() -> race);
            }
        });
    }

    private AuthResponse toResponse(TokenService.Tokens t) {
        return new AuthResponse(t.accessToken(), t.refreshToken(), t.expiresInSeconds(), UserDto.from(t.user()));
    }
}
