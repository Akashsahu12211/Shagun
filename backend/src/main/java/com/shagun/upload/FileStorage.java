package com.shagun.upload;

import java.io.IOException;
import java.io.InputStream;

public interface FileStorage {
    void write(String name, byte[] bytes) throws IOException;
    InputStream open(String name) throws IOException;
    void delete(String name) throws IOException;
}
