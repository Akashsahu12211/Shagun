package com.shagun.upload;

import com.shagun.common.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;

@Entity
@Table(name = "uploads")
public class Upload extends BaseEntity {
    @Column(name = "user_id", nullable = false)
    private Long userId;
    @Column(nullable = false, length = 36, unique = true)
    private String filename;
    protected Upload() {}
    public Upload(long userId, String filename) { this.userId = userId; this.filename = filename; }
    public String getFilename() { return filename; }
    public Long getUserId() { return userId; }
}
