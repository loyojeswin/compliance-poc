@echo off
REM Build Compliance POC Script (Windows)
REM This script builds the compliance POC application

echo 🔍 Building Compliance POC - Real-time Dashboard...

REM Check if Maven is installed
mvn --version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Maven is not installed or not in PATH
    exit /b 1
)

REM Check if Java is installed
java -version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Java is not installed or not in PATH
    exit /b 1
)

REM Get script directory
set SCRIPT_DIR=%~dp0
set PROJECT_ROOT=%SCRIPT_DIR%..

echo [INFO] Project root: %PROJECT_ROOT%

REM Change to project root
cd "%PROJECT_ROOT%"

REM Check if pom.xml exists
if not exist "pom.xml" (
    echo [ERROR] pom.xml not found in project root
    exit /b 1
)

echo [INFO] Building Compliance POC application...

REM Clean and compile
mvn clean compile
if %errorlevel% neq 0 (
    echo [ERROR] Failed to compile Compliance POC
    exit /b 1
)
echo [INFO] ✅ Successfully compiled Compliance POC

REM Run tests
mvn test
if %errorlevel% neq 0 (
    echo [WARN] ⚠️  Tests failed for Compliance POC (continuing build)
) else (
    echo [INFO] ✅ Tests passed for Compliance POC
)

REM Package
mvn package -DskipTests
if %errorlevel% neq 0 (
    echo [ERROR] Failed to package Compliance POC
    exit /b 1
)
echo [INFO] ✅ Successfully packaged Compliance POC

REM Create Docker image
docker --version >nul 2>&1
if %errorlevel% equ 0 (
    echo [INFO] Building Docker image...
    
    REM Create Dockerfile if it doesn't exist
    if not exist "src\Dockerfile" (
        echo [INFO] Creating Dockerfile...
        (
            echo FROM openjdk:17-jdk-slim
            echo.
            echo WORKDIR /app
            echo.
            echo COPY target/compliance-poc-*.jar app.jar
            echo.
            echo EXPOSE 8080
            echo.
            echo ENTRYPOINT ["java", "-jar", "app.jar"]
        ) > src\Dockerfile
    )
    
    REM Build Docker image
    docker build -t compliance-poc:latest ./src
    if %errorlevel% equ 0 (
        echo [INFO] ✅ Successfully built Docker image
    ) else (
        echo [WARN] ⚠️  Failed to build Docker image (continuing)
    )
) else (
    echo [WARN] Docker not found, skipping image build
)

echo [INFO] 🎉 Compliance POC build completed successfully!

REM Display build information
echo [INFO] Build artifacts:
dir target\compliance-poc*.jar /b 2>nul
if %errorlevel% equ 0 (
    for %%f in (target\compliance-poc*.jar) do (
        echo   - JAR File: target\%%f
    )
)

if exist "src\Dockerfile" (
    echo   - Docker Image: compliance-poc:latest
)

echo [INFO] 🚀 To run Compliance POC:
echo   Local: java -jar target\compliance-poc-*.jar
echo   Spring Boot: mvn spring-boot:run
echo   Docker: docker run -p 8080:8080 compliance-poc:latest
echo   Full Stack: docker-compose up -d

echo [INFO] 🔍 Compliance POC Features:
echo   - Real-time compliance event monitoring
echo   - Apache Kafka integration for event streaming
echo   - ClickHouse database for analytics
echo   - ECharts dashboard for visualization
echo   - Spring Boot 3.2 with Java 17
echo   - RESTful API for compliance data
echo   - Real-time data processing
echo   - Interactive dashboard with Bootstrap 5

echo [INFO] 📊 Access Points:
echo   - Application: http://localhost:8080
echo   - Kafka UI: http://localhost:8090
echo   - Grafana: http://localhost:3000 (if monitoring enabled)
echo   - ClickHouse: localhost:8123 (direct access)

echo [INFO] 🔧 Additional Services:
echo   - Kafka UI: docker-compose up -d
echo   - Monitoring: docker-compose --profile monitoring up -d
echo   - Tools: docker-compose --profile tools up -d
echo   - Production: docker-compose --profile production up -d

echo [INFO] 🧪 Testing Compliance POC:
echo   - Health Check: curl http://localhost:8080/actuator/health
echo   - API Test: curl http://localhost:8080/api/compliance/events
echo   - Send Event: curl -X POST http://localhost:8080/api/compliance/events -H "Content-Type: application/json" -d "{\"eventType\":\"test\",\"description\":\"Test event\"}"

echo [INFO] 📚 Configuration:
echo   - Kafka Topic: compliance-events
echo   - Database: ClickHouse compliance_db
echo   - Batch Size: 100 events
echo   - Flush Interval: 5000ms

echo [INFO] 🔍 Monitoring and Debugging:
echo   - Application Logs: docker-compose logs compliance-poc
echo   - Kafka Logs: docker-compose logs kafka
echo   - Database Logs: docker-compose logs clickhouse
echo   - All Services: docker-compose logs

pause
