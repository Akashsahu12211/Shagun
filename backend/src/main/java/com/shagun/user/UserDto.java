package com.shagun.user;

public record UserDto(Long id, String mobile, String name, boolean profileComplete) {
    public static UserDto from(User u) {
        return new UserDto(u.getId(), u.getMobile(), u.getName(), u.isProfileComplete());
    }
}
