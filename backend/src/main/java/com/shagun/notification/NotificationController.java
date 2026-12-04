package com.shagun.notification;

import com.shagun.notification.NotificationService.Response;
import com.shagun.security.CurrentUser;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/v1/me/notifications")
public class NotificationController {
    private final NotificationService service;
    public NotificationController(NotificationService service) { this.service = service; }

    @GetMapping
    public List<Response> list(@RequestParam(defaultValue = "0") int page,
                               @RequestParam(defaultValue = "50") int size) {
        return service.list(CurrentUser.id(), page, size);
    }

    @GetMapping("/unread-count")
    public Map<String, Long> unread() { return Map.of("count", service.unread(CurrentUser.id())); }

    @PutMapping("/{id}/read")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void markRead(@PathVariable long id) { service.markRead(CurrentUser.id(), id); }

    @PutMapping("/read-all")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void markAllRead() { service.markAllRead(CurrentUser.id()); }
}
