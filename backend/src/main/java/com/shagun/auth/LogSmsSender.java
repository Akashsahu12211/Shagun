package com.shagun.auth;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/** Development sender: prints the SMS to the console instead of sending it. */
@Component
@Profile("!prod")
public class LogSmsSender implements SmsSender {
    private static final Logger log = LoggerFactory.getLogger(LogSmsSender.class);

    @Override
    public void send(String mobile, String message) {
        log.info("[DEV SMS] to={} message={}", mobile, message);
    }
}
