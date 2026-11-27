package com.shagun.catalog;

import com.shagun.catalog.LinkPreviewService.LinkPreview;
import jakarta.validation.constraints.NotBlank;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Validated
@RestController
@RequestMapping("/api/v1/link-preview")
public class LinkPreviewController {
    private final LinkPreviewService service;

    public LinkPreviewController(LinkPreviewService service) {
        this.service = service;
    }

    @GetMapping
    public LinkPreview preview(@RequestParam @NotBlank String url) {
        return service.preview(url);
    }
}
