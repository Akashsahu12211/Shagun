package com.shagun.upload;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

class LocalFileStorageTest {
    @TempDir Path directory;

    @Test
    void roundTripAndRejectUnsafeNames() throws Exception {
        FileStorage storage = new LocalFileStorage(directory.toString());
        String name = "0123456789abcdef0123456789abcdef.png";
        byte[] bytes = {1, 2, 3};
        storage.write(name, bytes);
        try (var stream = storage.open(name)) { assertArrayEquals(bytes, stream.readAllBytes()); }
        assertThrows(java.nio.file.FileAlreadyExistsException.class, () -> storage.write(name, bytes));
        assertThrows(IllegalArgumentException.class, () -> storage.open("../secret.png"));
        storage.delete(name);
        assertThrows(java.nio.file.NoSuchFileException.class, () -> storage.open(name));
    }
}
