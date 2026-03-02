package com.audit.poc;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class CompliancePocApplication {
    public static void main(String[] args) {
        SpringApplication.run(CompliancePocApplication.class, args);
    }
}
