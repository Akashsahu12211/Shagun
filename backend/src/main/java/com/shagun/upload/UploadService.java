package com.shagun.upload;

import com.shagun.common.ApiException;
import com.shagun.user.UserRepository;
import com.shagun.event.EventRepository;
import com.shagun.gift.GiftRepository;
import java.io.IOException;
import java.io.InputStream;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;

@Service
public class UploadService {
    private final ImageProcessor processor;
    private final FileStorage storage;
    private final UploadRepository uploads;
    private final UserRepository users;
    private final int dailyLimit;
    private final EventRepository events;
    private final GiftRepository gifts;

    public UploadService(ImageProcessor processor, FileStorage storage, UploadRepository uploads, UserRepository users,
                         EventRepository events, GiftRepository gifts,
                         @Value("${UPLOAD_DAILY_LIMIT:30}") int dailyLimit) {
        this.processor = processor;
        this.storage = storage;
        this.uploads = uploads;
        this.users = users;
        this.dailyLimit = dailyLimit;
        this.events = events;
        this.gifts = gifts;
    }

    @Transactional
    public String upload(long userId, MultipartFile file) {
        users.findByIdForUpdate(userId).orElseThrow(() -> ApiException.unauthorized("Account not found"));
        Instant dayStart = java.time.LocalDate.now(ZoneOffset.UTC).atStartOfDay().toInstant(ZoneOffset.UTC);
        if (uploads.countByUserIdAndCreatedAtGreaterThanEqual(userId, dayStart) >= dailyLimit)
            throw ApiException.tooMany("Daily image upload limit reached");
        if (file == null || file.isEmpty() || file.getSize() > ImageProcessor.MAX_BYTES)
            throw ApiException.badRequest("INVALID_IMAGE", "Choose an image no larger than 3 MB");
        try {
            byte[] image = processor.process(file.getBytes());
            String name = UUID.randomUUID().toString().replace("-", "") + ".png";
            storage.write(name, image);
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override public void afterCompletion(int status) {
                    if (status != STATUS_COMMITTED) {
                        try { storage.delete(name); }
                        catch (IOException ex) { org.slf4j.LoggerFactory.getLogger(UploadService.class).warn("Could not remove rolled-back upload {}", name, ex); }
                    }
                }
            });
            uploads.save(new Upload(userId, name));
            return "/files/" + name;
        } catch (IOException ex) {
            throw new IllegalStateException("Could not store image", ex);
        }
    }

    @Transactional(readOnly = true)
    public InputStream open(String name) {
        if (!name.matches("[0-9a-f]{32}\\.png") || uploads.findByFilename(name).isEmpty())
            throw ApiException.notFound("Image not found");
        try { return storage.open(name); }
        catch (IOException | IllegalArgumentException ex) { throw ApiException.notFound("Image not found"); }
    }

    /** Call while attaching a local image, so cleanup and ownership checks serialize. */
    public void requireOwnedIfLocal(long userId, String url) {
        if (url == null || url.isBlank()) return;
        if (!url.startsWith("/files/")) {
            if (url.contains("/files/")) throw ApiException.badRequest("INVALID_IMAGE", "Use the uploaded image path");
            return;
        }
        String name = url.substring("/files/".length());
        Upload upload = uploads.findByFilenameForUpdate(name).orElseThrow(() -> ApiException.notFound("Image not found"));
        if (upload.getUserId() != userId) throw ApiException.forbidden("This photo belongs to another account");
    }

    @org.springframework.scheduling.annotation.Scheduled(cron = "0 45 3 * * *")
    @Transactional
    public void removeOldOrphans() {
        Instant cutoff = Instant.now().minus(java.time.Duration.ofDays(2));
        for (Upload candidate : uploads.oldUnreferenced(cutoff, org.springframework.data.domain.PageRequest.of(0, 100))) {
            Upload upload = uploads.findByFilenameForUpdate(candidate.getFilename()).orElse(null);
            if (upload == null) continue;
            String url = "/files/" + upload.getFilename();
            if (events.existsByCoverUrl(url) || gifts.existsByImageUrl(url)) continue;
            String name = upload.getFilename();
            uploads.delete(upload);
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override public void afterCommit() {
                    try { storage.delete(name); }
                    catch (IOException ex) { org.slf4j.LoggerFactory.getLogger(UploadService.class).warn("Could not delete orphan image {}", name, ex); }
                }
            });
        }
    }
}
