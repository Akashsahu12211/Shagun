package com.shagun.upload;

import com.shagun.common.ApiException;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.Iterator;
import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.stream.ImageInputStream;
import org.springframework.stereotype.Component;

/** Validate the bytes and produce a metadata-free PNG with bounded dimensions. */
@Component
public class ImageProcessor {
    public static final int MAX_BYTES = 3 * 1024 * 1024;
    private static final int MAX_EDGE = 1200;
    private static final long MAX_PIXELS = 40_000_000L;
    private final java.util.concurrent.Semaphore decodeSlots = new java.util.concurrent.Semaphore(2);

    public byte[] process(byte[] bytes) {
        if (bytes == null || bytes.length == 0 || bytes.length > MAX_BYTES) {
            throw ApiException.badRequest("INVALID_IMAGE", "Choose an image no larger than 3 MB");
        }
        if (!decodeSlots.tryAcquire()) throw ApiException.tooMany("Image processing is busy. Please try again.");
        try {
            return processImage(bytes);
        } finally {
            decodeSlots.release();
        }
    }

    private byte[] processImage(byte[] bytes) {
        String expected = signature(bytes);
        if (expected == null) throw invalid();
        try (ImageInputStream input = ImageIO.createImageInputStream(new ByteArrayInputStream(bytes))) {
            Iterator<ImageReader> readers = ImageIO.getImageReaders(input);
            if (!readers.hasNext()) throw invalid();
            ImageReader reader = readers.next();
            try {
                reader.setInput(input, true, true);
                if (!reader.getFormatName().equalsIgnoreCase(expected)) throw invalid();
                int width = reader.getWidth(0);
                int height = reader.getHeight(0);
                if (width <= 0 || height <= 0 || (long) width * height > MAX_PIXELS) throw invalid();
                BufferedImage source = reader.read(0);
                if (source == null) throw invalid();
                double scale = Math.min(1.0, (double) MAX_EDGE / Math.max(width, height));
                int outWidth = Math.max(1, (int) Math.round(width * scale));
                int outHeight = Math.max(1, (int) Math.round(height * scale));
                BufferedImage clean = new BufferedImage(outWidth, outHeight, BufferedImage.TYPE_INT_ARGB);
                Graphics2D graphics = clean.createGraphics();
                try {
                    graphics.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BICUBIC);
                    graphics.drawImage(source, 0, 0, outWidth, outHeight, null);
                } finally {
                    graphics.dispose();
                }
                ByteArrayOutputStream output = new ByteArrayOutputStream();
                if (!ImageIO.write(clean, "png", output)) throw invalid();
                return output.toByteArray();
            } finally {
                reader.dispose();
            }
        } catch (IOException ex) {
            throw invalid();
        } catch (RuntimeException ex) {
            if (ex instanceof ApiException api) throw api;
            throw invalid();
        }
    }

    private static String signature(byte[] b) {
        if (b.length >= 8 && (b[0] & 255) == 0x89 && b[1] == 0x50 && b[2] == 0x4e && b[3] == 0x47
                && b[4] == 0x0d && b[5] == 0x0a && b[6] == 0x1a && b[7] == 0x0a) return "png";
        if (b.length >= 3 && (b[0] & 255) == 0xff && (b[1] & 255) == 0xd8 && (b[2] & 255) == 0xff) return "jpeg";
        if (b.length >= 12 && b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F'
                && b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P') return "webp";
        return null;
    }

    private static ApiException invalid() {
        return ApiException.badRequest("INVALID_IMAGE", "Choose a valid JPEG, PNG or WebP image");
    }
}
