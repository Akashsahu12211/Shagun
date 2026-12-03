package com.shagun.dashboard;

import com.shagun.dashboard.DashboardDtos.CommitmentDto;
import com.shagun.dashboard.DashboardDtos.DashboardResponse;
import com.shagun.security.CurrentUser;
import java.util.List;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/events/{eventId}")
public class DashboardController {
    private final DashboardService service;

    public DashboardController(DashboardService service) {
        this.service = service;
    }

    @GetMapping("/dashboard")
    public DashboardResponse dashboard(@PathVariable long eventId) {
        return service.dashboard(CurrentUser.id(), eventId);
    }

    @GetMapping("/commitments")
    public List<CommitmentDto> commitments(@PathVariable long eventId,
                                           @RequestParam(defaultValue = "0") int page,
                                           @RequestParam(defaultValue = "50") int size) {
        return service.commitments(CurrentUser.id(), eventId, page, size);
    }
}
