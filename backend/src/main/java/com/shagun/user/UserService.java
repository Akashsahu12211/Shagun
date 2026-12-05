package com.shagun.user;

import com.shagun.common.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserService {
    private final UserRepository users;

    public UserService(UserRepository users) {
        this.users = users;
    }

    @Transactional(readOnly = true)
    public UserDto me(long userId) {
        return UserDto.from(require(userId));
    }

    @Transactional
    public UserDto updateName(long userId, String name) {
        User u = require(userId);
        u.setName(name.trim());
        return UserDto.from(u);
    }

    public User require(long userId) {
        return users.findById(userId).filter(u -> !u.isDeleted()).orElseThrow(() -> ApiException.unauthorized("Account not found"));
    }
}
