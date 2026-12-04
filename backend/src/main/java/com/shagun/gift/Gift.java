package com.shagun.gift;

import com.shagun.common.BaseEntity;
import com.shagun.event.Event;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "gifts")
public class Gift extends BaseEntity {
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "event_id")
    private Event event;

    @Column(nullable = false, length = 150)
    private String title;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private Category category;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 10)
    private Priority priority;

    @Column(name = "price_inr", nullable = false)
    private long priceInr;

    @Column(nullable = false)
    private int quantity = 1;

    @Column(name = "store_name", length = 60)
    private String storeName;

    @Column(name = "product_url", length = 1000)
    private String productUrl;

    @Column(name = "image_url", length = 1000)
    private String imageUrl;

    @Column(length = 16)
    private String emoji;

    @Column(name = "host_note", length = 300)
    private String hostNote;

    @Column(name = "allow_contributions", nullable = false)
    private boolean allowContributions = true;

    @Column(nullable = false)
    private boolean received = false;

    protected Gift() {}

    public Gift(Event event) {
        this.event = event;
    }

    public Event getEvent() { return event; }
    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }
    public Category getCategory() { return category; }
    public void setCategory(Category category) { this.category = category; }
    public Priority getPriority() { return priority; }
    public void setPriority(Priority priority) { this.priority = priority; }
    public long getPriceInr() { return priceInr; }
    public void setPriceInr(long priceInr) { this.priceInr = priceInr; }
    public int getQuantity() { return quantity; }
    public void setQuantity(int quantity) { this.quantity = quantity; }
    public String getStoreName() { return storeName; }
    public void setStoreName(String storeName) { this.storeName = storeName; }
    public String getProductUrl() { return productUrl; }
    public void setProductUrl(String productUrl) { this.productUrl = productUrl; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public String getEmoji() { return emoji; }
    public void setEmoji(String emoji) { this.emoji = emoji; }
    public String getHostNote() { return hostNote; }
    public void setHostNote(String hostNote) { this.hostNote = hostNote; }
    public boolean isAllowContributions() { return allowContributions; }
    public void setAllowContributions(boolean allowContributions) { this.allowContributions = allowContributions; }
    public boolean isReceived() { return received; }
    public void setReceived(boolean received) { this.received = received; }
}
