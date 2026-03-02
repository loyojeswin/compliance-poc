# Compliance POC — Real-Time Dashboard

> Real-time compliance event monitoring using **Apache Kafka**, **ClickHouse**, and **ECharts**,
> built with **Spring Boot 3.2**.

---

## Tech Stack

| Layer        | Technology                        |
|--------------|-----------------------------------|
| Backend      | Spring Boot 3.2, Java 17          |
| Messaging    | Apache Kafka (Confluent 7.7.1)    |
| Database     | ClickHouse 25.x (Docker)          |
| Frontend     | HTML5, Bootstrap 5, ECharts 5.4   |
| Build Tool   | Maven                             |

---

## Project Structure

```
compliance-poc/
├── pom.xml
└── src/
    └── main/
        ├── java/com/audit/poc/
        │   ├── CompliancePocApplication.java
        │   ├── model/
        │   │   └── ComplianceEvent.java
        │   ├── kafka/
        │   │   └── KafkaProducerService.java
        │   ├── service/
        │   │   └── ClickHouseService.java
        │   └── controller/
        │       └── ComplianceController.java
        └── resources/
            ├── application.properties
            └── static/
                └── index.html
```

---

## Prerequisites

Before running the project, ensure the following are running:

| Service      | Host/Port               | Notes                        |
|--------------|-------------------------|------------------------------|
| Kafka Broker | `192.9.200.101:9092`    | Confluent 7.7.1              |
| ClickHouse   | `192.9.200.66:8123`     | Docker, user: admin          |
| Java         | 17+                     | `java -version`              |
| Maven        | 3.8+                    | `mvn -version`               |

---

## Infrastructure Setup

### 1. Start Kafka (on Kafka server)

```bash
cd ~/Downloads/confluent/confluent-7.7.1

# Start Zookeeper
bin/zookeeper-server-start -daemon etc/kafka/zookeeper.properties

# Wait 5 seconds, then start Kafka
bin/kafka-server-start -daemon etc/kafka/server.properties
```

### 2. Create Kafka Topic

```bash
bin/kafka-topics --create \
  --topic poc-compliance-events \
  --partitions 4 \
  --replication-factor 1 \
  --bootstrap-server 192.9.200.101:9092

# Verify
bin/kafka-topics --list --bootstrap-server 192.9.200.101:9092
```

### 3. Start ClickHouse (on ClickHouse server)

```bash
docker start clickhouse-server

# Verify
docker exec -it clickhouse-server \
  clickhouse-client -u admin --password admin \
  --query "SELECT version()"
```

### 4. Setup ClickHouse Tables

```bash
docker exec -it clickhouse-server clickhouse-client -u admin --password admin
```

Run the following SQL:

```sql
-- Database
CREATE DATABASE IF NOT EXISTS bank_audit;

-- Main table (ReplacingMergeTree for upsert by branchCode)
CREATE TABLE IF NOT EXISTS bank_audit.poc_compliance_events
(
    level             String,
    action            String,
    status            String,
    branchCode        String,
    branchName        String,
    auditedAcctObsCnt Int32,
    timestamp         DateTime DEFAULT now(),
    updatedAt         DateTime DEFAULT now()
)
ENGINE = ReplacingMergeTree(updatedAt)
PARTITION BY toYYYYMM(timestamp)
ORDER BY (branchCode);

-- Kafka engine table
CREATE TABLE IF NOT EXISTS bank_audit.poc_compliance_kafka_queue
(
    level             String,
    action            String,
    status            String,
    branchCode        String,
    branchName        String,
    auditedAcctObsCnt Int32,
    timestamp         String,
    updatedAt         String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list  = '192.9.200.101:9092',
    kafka_topic_list   = 'poc-compliance-events',
    kafka_group_name   = 'clickhouse-poc-consumer',
    kafka_format       = 'JSONEachRow',
    kafka_skip_broken_messages = 1;

-- Materialized view (auto-transfer: Kafka → MergeTree)
CREATE MATERIALIZED VIEW IF NOT EXISTS bank_audit.poc_compliance_events_mv
TO bank_audit.poc_compliance_events
AS
SELECT
    level,
    action,
    status,
    branchCode,
    branchName,
    auditedAcctObsCnt,
    parseDateTimeBestEffort(timestamp) AS timestamp,
    parseDateTimeBestEffort(updatedAt) AS updatedAt
FROM bank_audit.poc_compliance_kafka_queue;
```

---

## Configuration

Edit `src/main/resources/application.properties`:

```properties
server.port=8085
spring.application.name=compliance-poc

# Kafka
kafka.bootstrap-servers=192.9.200.101:9092

# ClickHouse
clickhouse.url=http://192.9.200.66:8123
clickhouse.user=admin
clickhouse.password=admin

# Jackson
spring.jackson.serialization.write-dates-as-timestamps=false

# Logging
logging.level.com.audit.poc=INFO
logging.level.org.apache.kafka=WARN
```

---

## Build & Run

```bash
# Clone / navigate to project
cd compliance-poc

# Build
mvn clean package -DskipTests

# Run
java -jar target/compliance-poc-1.0.0.jar
```

App starts at: **`http://localhost:8085`**

---

## API Reference

### Submit Compliance Event

```
POST /api/compliance
Content-Type: application/json
```

**Request Body:**

```json
{
  "branchCode": "BR001",
  "branchName": "IOB-Chennai",
  "level": "BRANCH",
  "action": "MAKER",
  "status": "PENDING",
  "auditedAcctObsCnt": 5
}
```

**Response:**

```json
{
  "success": true,
  "message": "Event submitted successfully",
  "branchCode": "BR001",
  "timestamp": "2026-02-23T17:00:00"
}
```

---

### Dashboard APIs

| Method | Endpoint                         | Description                        |
|--------|----------------------------------|------------------------------------|
| GET    | `/api/dashboard/summary`         | Total events, pending, approved    |
| GET    | `/api/dashboard/level-status`    | Events grouped by level and status |
| GET    | `/api/dashboard/action-distribution` | Maker vs Checker counts        |
| GET    | `/api/dashboard/top-branches`    | Top 10 branches by observation     |
| GET    | `/api/dashboard/status-distribution` | Pending/Approved/Rejected pie  |

---

## Dashboard Features

| Chart                        | Type          | Description                          |
|------------------------------|---------------|--------------------------------------|
| Level vs Status              | Grouped Bar   | Compliance events per level + status |
| Action Distribution          | Pie Chart     | Maker vs Checker split               |
| Top Branches by Observations | Horizontal Bar| Top 10 branches by audit count       |
| Status Distribution          | Donut Chart   | Overall status breakdown             |
| Summary Cards                | KPI Cards     | Total, Pending, Approved, Branches   |

> Dashboard **auto-refreshes every 5 seconds.**

---

## Data Flow

```
┌─────────────────────┐
│  Browser Form       │  User enters BranchCode, Level, Action, Status
└────────┬────────────┘
         │ POST /api/compliance
         ▼
┌─────────────────────┐
│  Spring Boot App    │  Serializes to JSON
│  (port 8085)        │
└────────┬────────────┘
         │ KafkaProducer.send()
         ▼
┌─────────────────────┐
│  Kafka Topic        │  poc-compliance-events (4 partitions)
│  192.9.200.101:9092 │
└────────┬────────────┘
         │ Kafka Engine (auto-consume)
         ▼
┌─────────────────────┐
│  ClickHouse         │  ReplacingMergeTree (upsert by branchCode)
│  192.9.200.66:8123  │
└────────┬────────────┘
         │ HTTP API (POST queries)
         ▼
┌─────────────────────┐
│  ECharts Dashboard  │  Real-time charts, auto-refresh 5s
└─────────────────────┘
```

---

## Verify Data Flow

### Watch Kafka Events (Live):

```bash
cd ~/Downloads/confluent/confluent-7.7.1

bin/kafka-console-consumer \
  --topic poc-compliance-events \
  --from-beginning \
  --bootstrap-server 192.9.200.101:9092
```

### Query ClickHouse:

```sql
-- Check data
SELECT * FROM bank_audit.poc_compliance_events ORDER BY updatedAt DESC LIMIT 10;

-- Summary
SELECT level, action, status, count(1) AS total
FROM bank_audit.poc_compliance_events
GROUP BY level, action, status
ORDER BY level, action;
```

---

## Known Notes

- `ReplacingMergeTree` deduplicates by `branchCode` — submitting the same branch
  code with different values **updates** the existing record.
- Dashboard uses **POST requests** to ClickHouse HTTP API to avoid URL encoding
  issues with SQL special characters.
- `spring-kafka` is intentionally **excluded** — raw `kafka-clients` is used to
  avoid `spring-messaging` version conflicts with legacy Spring MVC apps.

---

## Existing App Integration

> This POC uses **separate** Kafka topic and ClickHouse table.

| Item         | Legacy App                 | POC App                      |
|--------------|----------------------------|------------------------------|
| Kafka Topic  | `compliance-events`        | `poc-compliance-events`      |
| CH Table     | `bank_audit.compliance_events` | `bank_audit.poc_compliance_events` |
| Port         | Tomcat (8080)              | Spring Boot (8085)           |
| Stack        | Spring MVC + iBatis        | Spring Boot 3.2              |

---

## Author

**Loyo Jeswin** — Compliance Dashboard POC
