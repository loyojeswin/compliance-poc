#!/bin/bash

# Build Compliance POC Script
# This script builds the compliance POC application

echo "🔍 Building Compliance POC - Real-time Dashboard..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Maven is installed
if ! command -v mvn &> /dev/null; then
    print_error "Maven is not installed or not in PATH"
    exit 1
fi

# Check if Java is installed
if ! command -v java &> /dev/null; then
    print_error "Java is not installed or not in PATH"
    exit 1
fi

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

print_status "Project root: $PROJECT_ROOT"

# Change to project root
cd "$PROJECT_ROOT"

# Check if pom.xml exists
if [ ! -f "pom.xml" ]; then
    print_error "pom.xml not found in project root"
    exit 1
fi

print_status "Building Compliance POC application..."

# Clean and compile
if mvn clean compile; then
    print_status "✅ Successfully compiled Compliance POC"
else
    print_error "❌ Failed to compile Compliance POC"
    exit 1
fi

# Run tests
if mvn test; then
    print_status "✅ Tests passed for Compliance POC"
else
    print_warning "⚠️  Tests failed for Compliance POC (continuing build)"
fi

# Package
if mvn package -DskipTests; then
    print_status "✅ Successfully packaged Compliance POC"
else
    print_error "❌ Failed to package Compliance POC"
    exit 1
fi

# Create Docker image
if command -v docker &> /dev/null; then
    print_status "Building Docker image..."
    
    # Create Dockerfile if it doesn't exist
    if [ ! -f "src/Dockerfile" ]; then
        print_status "Creating Dockerfile..."
        cat > src/Dockerfile << 'EOF'
FROM openjdk:17-jdk-slim

WORKDIR /app

COPY target/compliance-poc-*.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
EOF
    fi
    
    # Build Docker image
    if docker build -t compliance-poc:latest ./src; then
        print_status "✅ Successfully built Docker image"
    else
        print_warning "⚠️  Failed to build Docker image (continuing)"
    fi
else
    print_warning "Docker not found, skipping image build"
fi

print_status "🎉 Compliance POC build completed successfully!"

# Display build information
print_status "Build artifacts:"
if [ -f "target/compliance-poc-*.jar" ]; then
    jar_file=$(find target -name "compliance-poc-*.jar" -not -name "*-sources.jar" | head -1)
    echo "  - JAR File: $jar_file"
fi

if [ -f "src/Dockerfile" ]; then
    echo "  - Docker Image: compliance-poc:latest"
fi

print_status "🚀 To run Compliance POC:"
echo "  Local: java -jar target/compliance-poc-*.jar"
echo "  Spring Boot: mvn spring-boot:run"
echo "  Docker: docker run -p 8080:8080 compliance-poc:latest"
echo "  Full Stack: docker-compose up -d"

print_status "🔍 Compliance POC Features:"
echo "  - Real-time compliance event monitoring"
echo "  - Apache Kafka integration for event streaming"
echo "  - ClickHouse database for analytics"
echo "  - ECharts dashboard for visualization"
echo "  - Spring Boot 3.2 with Java 17"
echo "  - RESTful API for compliance data"
echo "  - Real-time data processing"
echo "  - Interactive dashboard with Bootstrap 5"

print_status "📊 Access Points:"
echo "  - Application: http://localhost:8080"
echo "  - Kafka UI: http://localhost:8090"
echo "  - Grafana: http://localhost:3000 (if monitoring enabled)"
echo "  - ClickHouse: localhost:8123 (direct access)"

print_status "🔧 Additional Services:"
echo "  - Kafka UI: docker-compose up -d"
echo "  - Monitoring: docker-compose --profile monitoring up -d"
echo "  - Tools: docker-compose --profile tools up -d"
echo "  - Production: docker-compose --profile production up -d"

print_status "🧪 Testing Compliance POC:"
echo "  - Health Check: curl http://localhost:8080/actuator/health"
echo "  - API Test: curl http://localhost:8080/api/compliance/events"
echo "  - Send Event: curl -X POST http://localhost:8080/api/compliance/events -H 'Content-Type: application/json' -d '{\"eventType\":\"test\",\"description\":\"Test event\"}'"

print_status "📚 Configuration:"
echo "  - Kafka Topic: compliance-events"
echo "  - Database: ClickHouse compliance_db"
echo "  - Batch Size: 100 events"
echo "  - Flush Interval: 5000ms"

print_status "🔍 Monitoring and Debugging:"
echo "  - Application Logs: docker-compose logs compliance-poc"
echo "  - Kafka Logs: docker-compose logs kafka"
echo "  - Database Logs: docker-compose logs clickhouse"
echo "  - All Services: docker-compose logs"
