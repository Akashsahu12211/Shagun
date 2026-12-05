package com.shagun.auth;

import com.shagun.config.AppProperties;
import java.nio.charset.StandardCharsets;
import java.util.HexFormat;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Service
public class PhoneIdentityLock {
    private final JdbcTemplate jdbc;
    private final byte[] secret;
    public PhoneIdentityLock(JdbcTemplate jdbc, AppProperties properties) {
        this.jdbc = jdbc;
        this.secret = properties.jwt().secret().getBytes(StandardCharsets.UTF_8);
    }
    private String key(String phone) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret, "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal(("phone-lock:" + phone).getBytes(StandardCharsets.UTF_8)));
        } catch (java.security.GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }
    @Transactional(propagation = Propagation.MANDATORY)
    public void acquire(String phone) {
        jdbc.update("INSERT INTO auth_phone_locks(lock_key) VALUES (?) ON DUPLICATE KEY UPDATE lock_key = VALUES(lock_key)", key(phone));
    }
    @Transactional(propagation = Propagation.MANDATORY)
    public void release(String phone) {
        jdbc.update("DELETE FROM auth_phone_locks WHERE lock_key = ?", key(phone));
    }
}
