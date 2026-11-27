package com.shagun.auth;

/** Abstraction over the SMS gateway. Plug in MSG91 / Twilio / Gupshup for production. */
public interface SmsSender {
    void send(String mobile, String message);
}
