package com.shagun.upload;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class LocalFileStorage implements FileStorage {
    private final Path directory;

    public LocalFileStorage(@Value("${UPLOAD_DIRECTORY:./uploads}") String directory) {
        this.directory = Path.of(directory).toAbsolutePath().normalize();
    }

    private Path path(String name) {
        if (name == null || !name.matches("[0-9a-f]{32}\\.png")) throw new IllegalArgumentException("Invalid filename");
        return directory.resolve(name);
    }

    @Override
    public void write(String name, byte[] bytes) throws IOException {
        Path file = path(name);
        Files.createDirectories(directory);
        Files.write(file, bytes, StandardOpenOption.CREATE_NEW, StandardOpenOption.WRITE);
    }

    @Override
    public InputStream open(String name) throws IOException {
        Path file = path(name);
        if (!Files.isRegularFile(file, LinkOption.NOFOLLOW_LINKS)) throw new java.nio.file.NoSuchFileException(name);
        return Files.newInputStream(file, LinkOption.NOFOLLOW_LINKS);
    }

    @Override
    public void delete(String name) throws IOException {
        Files.deleteIfExists(path(name));
    }
}
