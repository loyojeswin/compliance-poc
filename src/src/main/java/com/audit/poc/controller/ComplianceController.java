package com.audit.poc.controller;

import com.audit.poc.kafka.KafkaProducerService;
import com.audit.poc.model.ComplianceEvent;
import com.audit.poc.service.ClickHouseService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.*;

@RestController
@RequestMapping("/api")
@CrossOrigin(origins = "*")
public class ComplianceController {

    private static final Logger log = LoggerFactory.getLogger(ComplianceController.class);

    @Autowired private KafkaProducerService kafkaProducerService;
    @Autowired private ClickHouseService clickHouseService;

    @PostMapping("/compliance")
    public ResponseEntity<Map<String, Object>> submitEvent(
            @RequestBody ComplianceEvent event) {
        Map<String, Object> res = new LinkedHashMap<>();
        try {
            event.setTimestamp(LocalDateTime.now());
            event.setUpdatedAt(LocalDateTime.now());
            kafkaProducerService.sendEvent(event);
            res.put("success", true);
            res.put("message", "Event submitted successfully");
            res.put("branchCode", event.getBranchCode());
            res.put("timestamp", event.getTimestamp().toString());
            return ResponseEntity.ok(res);
        } catch (Exception e) {
            res.put("success", false);
            res.put("message", "Failed: " + e.getMessage());
            return ResponseEntity.internalServerError().body(res);
        }
    }

    @GetMapping("/dashboard/summary")
    public ResponseEntity<Map<String, Object>> getSummary() {
        return ResponseEntity.ok(clickHouseService.getOverallSummary());
    }

    @GetMapping("/dashboard/level-status")
    public ResponseEntity<List<Map<String, Object>>> getLevelStatus() {
        return ResponseEntity.ok(clickHouseService.getLevelStatusSummary());
    }

    @GetMapping("/dashboard/action-distribution")
    public ResponseEntity<List<Map<String, Object>>> getActionDist() {
        return ResponseEntity.ok(clickHouseService.getActionDistribution());
    }

    @GetMapping("/dashboard/top-branches")
    public ResponseEntity<List<Map<String, Object>>> getTopBranches() {
        return ResponseEntity.ok(clickHouseService.getTopBranches());
    }

    @GetMapping("/dashboard/status-distribution")
    public ResponseEntity<List<Map<String, Object>>> getStatusDist() {
        return ResponseEntity.ok(clickHouseService.getStatusDistribution());
    }
}
