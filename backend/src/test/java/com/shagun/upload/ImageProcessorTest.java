package com.shagun.upload;

import static org.junit.jupiter.api.Assertions.*;

import com.shagun.common.ApiException;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.Test;

class ImageProcessorTest {
    private final ImageProcessor processor = new ImageProcessor();

    @Test
    void resizesAndReencodesPng() throws Exception {
        BufferedImage source = new BufferedImage(2400, 600, BufferedImage.TYPE_INT_RGB);
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        assertTrue(ImageIO.write(source, "png", bytes));
        BufferedImage result = ImageIO.read(new ByteArrayInputStream(processor.process(bytes.toByteArray())));
        assertEquals(1200, result.getWidth());
        assertEquals(300, result.getHeight());
    }

    @Test
    void convertsJpegToPng() throws Exception {
        BufferedImage source = new BufferedImage(10, 20, BufferedImage.TYPE_INT_RGB);
        ByteArrayOutputStream bytes = new ByteArrayOutputStream();
        assertTrue(ImageIO.write(source, "jpeg", bytes));
        byte[] result = processor.process(bytes.toByteArray());
        assertEquals(0x89, result[0] & 255);
        assertEquals('P', result[1]);
        assertEquals(20, ImageIO.read(new ByteArrayInputStream(result)).getHeight());
    }

    @Test
    void convertsWebpToPng() throws Exception {
        byte[] webp = java.util.Base64.getDecoder().decode("UklGRjIAAABXRUJQVlA4ICYAAABwAQCdASoDAAIAAUAmJaACdAGIQAD+9wpng/+Wf/7Lf9lvCAAAAA==");
        BufferedImage result = ImageIO.read(new ByteArrayInputStream(processor.process(webp)));
        assertEquals(3, result.getWidth());
        assertEquals(2, result.getHeight());
    }

    @Test
    void stripsPngTextMetadata() throws Exception {
        BufferedImage source = new BufferedImage(2, 2, BufferedImage.TYPE_INT_RGB);
        ByteArrayOutputStream original = new ByteArrayOutputStream();
        ImageIO.write(source, "png", original);
        byte[] png = original.toByteArray();
        byte[] text = "Comment\0private-location-marker".getBytes(java.nio.charset.StandardCharsets.ISO_8859_1);
        byte[] type = "tEXt".getBytes(java.nio.charset.StandardCharsets.US_ASCII);
        java.util.zip.CRC32 crc = new java.util.zip.CRC32();
        crc.update(type); crc.update(text);
        ByteArrayOutputStream modified = new ByteArrayOutputStream();
        modified.write(png, 0, png.length - 12);
        java.io.DataOutputStream chunk = new java.io.DataOutputStream(modified);
        chunk.writeInt(text.length); chunk.write(type); chunk.write(text); chunk.writeInt((int) crc.getValue());
        chunk.write(png, png.length - 12, 12);
        assertFalse(new String(processor.process(modified.toByteArray()), java.nio.charset.StandardCharsets.ISO_8859_1).contains("private-location-marker"));
    }

    @Test
    void rejectsInvalidTruncatedAndOversizedInput() {
        assertThrows(ApiException.class, () -> processor.process(new byte[0]));
        assertThrows(ApiException.class, () -> processor.process(new byte[ImageProcessor.MAX_BYTES + 1]));
        assertThrows(ApiException.class, () -> processor.process(new byte[]{(byte) 0xff, (byte) 0xd8, (byte) 0xff}));
        assertThrows(ApiException.class, () -> processor.process("not an image".getBytes()));
    }

    @Test
    void rejectsHugeDimensionsBeforeDecodingPixels() throws Exception {
        ByteArrayOutputStream original = new ByteArrayOutputStream();
        ImageIO.write(new BufferedImage(1, 1, BufferedImage.TYPE_INT_RGB), "png", original);
        byte[] png = original.toByteArray();
        java.nio.ByteBuffer.wrap(png, 16, 8).putInt(100_000).putInt(100_000);
        java.util.zip.CRC32 crc = new java.util.zip.CRC32();
        crc.update(png, 12, 17);
        java.nio.ByteBuffer.wrap(png, 29, 4).putInt((int) crc.getValue());
        assertThrows(ApiException.class, () -> processor.process(png));
    }

    @Test
    void malformedWebpDoesNotLeakDecoderExceptions() {
        byte[] valid = java.util.Base64.getDecoder().decode("UklGRjIAAABXRUJQVlA4ICYAAABwAQCdASoDAAIAAUAmJaACdAGIQAD+9wpng/+Wf/7Lf9lvCAAAAA==");
        java.util.Random random = new java.util.Random(42);
        for (int i = 0; i < 20; i++) {
            byte[] damaged = valid.clone();
            int offset = 12 + random.nextInt(damaged.length - 12);
            damaged[offset] ^= (byte) (1 << random.nextInt(8));
            try { processor.process(damaged); }
            catch (ApiException expected) { /* malformed files are rejected as client errors */ }
        }
    }
}
