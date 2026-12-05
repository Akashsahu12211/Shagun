package com.shagun.user;

import com.shagun.common.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;

@Entity
@Table(name = "users")
public class User extends BaseEntity {
    @Column(unique = true, length = 16)
    private String mobile;

    @Column(length = 100)
    private String name;
    @Column(name = "token_version", nullable = false)
    private long tokenVersion;
    @Column(nullable = false)
    private boolean deleted;

    protected User() {}

    public User(String mobile) {
        this.mobile = mobile;
    }

    public String getMobile() { return mobile; }
    public String getName() { return name; }
    public long getTokenVersion() { return tokenVersion; }
    public void invalidateSessions() { tokenVersion++; }
    public boolean isDeleted() { return deleted; }
    public void anonymize() {
        mobile = null;
        name = "Deleted user";
        deleted = true;
        invalidateSessions();
    }
    public void setName(String name) { this.name = name; }
    public boolean isProfileComplete() { return name != null && !name.isBlank(); }

    /** Name shown to hosts and in activity feeds. */
    public String displayName() {
        if (isProfileComplete()) {
            return name;
        }
        String last4 = mobile.length() >= 4 ? mobile.substring(mobile.length() - 4) : mobile;
        return "Guest " + last4;
    }
}
