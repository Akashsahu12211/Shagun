package com.shagun.event;

import com.shagun.event.EventDtos.EventRequest;
import com.shagun.event.EventDtos.EventResponse;
import com.shagun.event.EventDtos.ShareResponse;
import com.shagun.security.CurrentUser;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/events")
public class EventController {
    private final EventService service;

    public EventController(EventService service) {
        this.service = service;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public EventResponse create(@Valid @RequestBody EventRequest req) {
        return service.create(CurrentUser.id(), req);
    }

    @GetMapping("/mine")
    public List<EventResponse> mine(@RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "50") int size) {
        return service.mine(CurrentUser.id(), page, size);
    }

    @GetMapping("/{id}")
    public EventResponse get(@PathVariable long id) {
        return service.get(CurrentUser.id(), id);
    }

    @PutMapping("/{id}")
    public EventResponse update(@PathVariable long id, @Valid @RequestBody EventRequest req) {
        return service.update(CurrentUser.id(), id, req);
    }

    @PostMapping("/{id}/publish")
    public EventResponse publish(@PathVariable long id) {
        return service.publish(CurrentUser.id(), id);
    }

    @PostMapping("/{id}/archive")
    public EventResponse archive(@PathVariable long id) {
        return service.archive(CurrentUser.id(), id);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable long id) {
        service.delete(CurrentUser.id(), id);
    }

    @GetMapping("/{id}/share")
    public ShareResponse share(@PathVariable long id) {
        return service.share(CurrentUser.id(), id);
    }
}
