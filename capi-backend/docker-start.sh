#!/bin/bash

# CAPI Backend Docker Startup Script
set -e

echo "🐳 Starting CAPI Backend with Docker..."

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    print_error "Docker is not running. Please start Docker and try again."
    exit 1
fi

print_success "Docker is running"

# Check if docker-compose is available
if ! command -v docker-compose &> /dev/null; then
    print_error "docker-compose is not installed. Please install docker-compose and try again."
    exit 1
fi

print_success "docker-compose is available"

# Build and start services
print_status "Building and starting services..."
docker-compose up --build -d

# Wait for services to be healthy
print_status "Waiting for services to be healthy..."
sleep 5

# Check PostgreSQL health
print_status "Checking PostgreSQL connection..."
timeout=60
counter=0
while ! docker-compose exec postgres pg_isready -U capi_user -d capi_db > /dev/null 2>&1; do
    if [ $counter -ge $timeout ]; then
        print_error "PostgreSQL failed to start within $timeout seconds"
        docker-compose logs postgres
        exit 1
    fi
    print_status "Waiting for PostgreSQL... ($counter/$timeout)"
    sleep 1
    ((counter++))
done

print_success "PostgreSQL is ready"

# Check Backend health
print_status "Checking Backend health..."
timeout=60
counter=0
while ! curl -f http://localhost:8080/health > /dev/null 2>&1; do
    if [ $counter -ge $timeout ]; then
        print_error "Backend failed to start within $timeout seconds"
        docker-compose logs backend
        exit 1
    fi
    print_status "Waiting for Backend... ($counter/$timeout)"
    sleep 1
    ((counter++))
done

print_success "Backend is ready"

# Show service status
echo ""
print_success "🚀 CAPI Backend is running!"
echo ""
echo "📊 Service URLs:"
echo "  • Backend API: http://localhost:8080"
echo "  • Health Check: http://localhost:8080/health"
echo "  • Demo Portfolio: http://localhost:8080/api/portfolio/demo"
echo "  • Asset Search: http://localhost:8080/api/assets/search?query=bitcoin"
echo ""
echo "🗄️ Database:"
echo "  • PostgreSQL: localhost:5432"
echo "  • Database: capi_db"
echo "  • User: capi_user"
echo ""
echo "🔧 Docker Commands:"
echo "  • View logs: docker-compose logs -f"
echo "  • Stop services: docker-compose down"
echo "  • Restart services: docker-compose restart"
echo ""

# Test API endpoints
print_status "Testing API endpoints..."

echo "Testing /health endpoint:"
curl -s http://localhost:8080/health | jq . || print_warning "jq not installed, showing raw output:"

echo ""
echo "Testing /api/portfolio/demo endpoint:"
curl -s http://localhost:8080/api/portfolio/demo | jq '.total_value, .assets | length' || print_warning "Demo portfolio test failed"

echo ""
print_success "✅ All systems operational!"
print_status "You can now test the iOS app with the backend running on http://localhost:8080"