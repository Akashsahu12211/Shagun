package com.shagun.catalog;

import com.shagun.common.BaseEntity;
import com.shagun.gift.Category;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;

@Entity
@Table(name = "catalog_items")
public class CatalogItem extends BaseEntity {
    @Column(nullable = false, length = 150)
    private String title;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private Category category;

    @Column(name = "price_inr", nullable = false)
    private long priceInr;

    @Column(nullable = false, length = 16)
    private String emoji;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    protected CatalogItem() {}

    public String getTitle() { return title; }
    public Category getCategory() { return category; }
    public long getPriceInr() { return priceInr; }
    public String getEmoji() { return emoji; }
}
