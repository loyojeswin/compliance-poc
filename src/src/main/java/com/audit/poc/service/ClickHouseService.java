package com.audit.poc.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestTemplate;

import java.util.*;

@Service
public class ClickHouseService {

    private static final Logger log = LoggerFactory.getLogger(ClickHouseService.class);

    @Value("${clickhouse.url}")
    private String clickhouseUrl;

    @Value("${clickhouse.user}")
    private String clickhouseUser;

    @Value("${clickhouse.password}")
    private String clickhousePassword;

    private final RestTemplate restTemplate = new RestTemplate();
    private final ObjectMapper objectMapper = new ObjectMapper();

    // ✅ Use POST - avoids URL encoding issues with count(*), spaces, newlines
    private String executeQuery(String sql) {
        try {
            String url = String.format("%s/?user=%s&password=%s&default_format=JSONEachRow",
                    clickhouseUrl, clickhouseUser, clickhousePassword);

            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.TEXT_PLAIN);

            HttpEntity<String> request = new HttpEntity<>(sql, headers);

            ResponseEntity<String> response = restTemplate.exchange(
                    url, HttpMethod.POST, request, String.class);

            log.info("ClickHouse response: {}", response.getBody());
            return response.getBody();

        } catch (Exception e) {
            log.error("ClickHouse query failed: {}", e.getMessage());
            return "";
        }
    }

    private List<Map<String, Object>> parseRows(String raw) {
        List<Map<String, Object>> result = new ArrayList<>();
        if (raw == null || raw.isBlank()) return result;
        try {
            for (String line : raw.split("\n")) {
                if (!line.isBlank())
                    result.add(objectMapper.readValue(line.trim(),
                            new TypeReference<>() {}));
            }
        } catch (Exception e) {
            log.error("Parse error: {}", e.getMessage());
        }
        return result;
    }

    public Map<String, Object> getOverallSummary() {
        String sql = "SELECT count(1) AS totalEvents, " +
                "countIf(status='PENDING') AS pending, " +
                "countIf(status='APPROVED') AS approved, " +
                "countIf(status='REJECTED') AS rejected, " +
                "count(DISTINCT branchCode) AS totalBranches " +
                "FROM bank_audit.poc_compliance_events";
        List<Map<String, Object>> rows = parseRows(executeQuery(sql));
        return rows.isEmpty() ? new HashMap<>() : rows.get(0);
    }

    public List<Map<String, Object>> getLevelStatusSummary() {
        String sql = "SELECT level, status, count(1) AS total " +
                "FROM bank_audit.poc_compliance_events " +
                "GROUP BY level, status ORDER BY level, status";
        return parseRows(executeQuery(sql));
    }

    public List<Map<String, Object>> getActionDistribution() {
        String sql = "SELECT action, count(1) AS total " +
                "FROM bank_audit.poc_compliance_events " +
                "GROUP BY action ORDER BY action";
        return parseRows(executeQuery(sql));
    }

    public List<Map<String, Object>> getTopBranches() {
        String sql = "SELECT branchCode, branchName, " +
                "sum(auditedAcctObsCnt) AS totalObs, " +
                "count(1) AS totalEvents " +
                "FROM bank_audit.poc_compliance_events " +
                "GROUP BY branchCode, branchName " +
                "ORDER BY totalObs DESC LIMIT 10";
        return parseRows(executeQuery(sql));
    }

    public List<Map<String, Object>> getStatusDistribution() {
        String sql = "SELECT status, count(1) AS total " +
                "FROM bank_audit.poc_compliance_events " +
                "GROUP BY status ORDER BY status";
        return parseRows(executeQuery(sql));
    }
}
