package com.shagun.notification;

/** Boundary for a future push provider; no external delivery is configured yet. */
public interface NotificationSender {
    void send(Notification notification);
}
