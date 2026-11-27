package com.shagun;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class ShagunApplication {
    public static void main(String[] args) {
        SpringApplication.run(ShagunApplication.class, args);
    }
}
