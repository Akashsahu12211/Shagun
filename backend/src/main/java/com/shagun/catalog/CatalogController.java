package com.shagun.catalog;

import com.shagun.gift.Category;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.TimeUnit;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/catalog")
public class CatalogController {
    public record CatalogItemDto(Long id, String title, Category category, long priceInr, String emoji) {}

    private final CatalogItemRepository repo;

    public CatalogController(CatalogItemRepository repo) {
        this.repo = repo;
    }

    /** The catalog is tiny, so filtering in memory keeps the query simple and portable. */
    @GetMapping
    public ResponseEntity<List<CatalogItemDto>> list(@RequestParam(required = false) Category category,
                                                     @RequestParam(required = false) String q) {
        String needle = q == null ? "" : q.trim().toLowerCase(Locale.ROOT);
        List<CatalogItemDto> body = repo.findAllByOrderBySortOrderAscIdAsc().stream()
                .filter(i -> category == null || i.getCategory() == category)
                .filter(i -> needle.isEmpty() || i.getTitle().toLowerCase(Locale.ROOT).contains(needle))
                .map(i -> new CatalogItemDto(i.getId(), i.getTitle(), i.getCategory(), i.getPriceInr(), i.getEmoji()))
                .toList();
        return ResponseEntity.ok().cacheControl(CacheControl.maxAge(1, TimeUnit.HOURS).cachePrivate()).body(body);
    }
}
