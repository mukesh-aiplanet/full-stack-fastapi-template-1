#!/usr/bin/env bash

# Exit on error
set -e

# Helper function to generate random string
generate_random_string() {
    python3 -c "import secrets; print(secrets.token_urlsafe(32))"
}

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Print with color
print_status() {
    echo -e "${GREEN}==>${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}Warning:${NC} $1"
}

# Check for required commands
check_dependencies() {
    print_status "Checking dependencies..."
    
    local missing_deps=()
    
    for cmd in docker docker-compose python3 openssl curl; do
        if ! command -v $cmd &> /dev/null; then
            missing_deps+=($cmd)
        fi
    done
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo "Error: Missing required dependencies: ${missing_deps[*]}"
        exit 1
    fi
}

# Prompt for configuration with defaults
setup_environment() {
    print_status "Setting up environment variables..."
    
    # Read existing .env if it exists
    if [ -f .env ]; then
        source .env
    fi
    
    # Domain setup
    read -p "Enter your domain (default: localhost): " DOMAIN
    DOMAIN=${DOMAIN:-localhost}
    
    # Environment type
    read -p "Enter environment type (production/staging) [default: production]: " ENVIRONMENT
    ENVIRONMENT=${ENVIRONMENT:-production}
    
    # Stack name defaulting to domain with dots replaced by dashes
    STACK_NAME=${DOMAIN//\./-}
    
    # Generate secure keys if not already set
    SECRET_KEY=${SECRET_KEY:-$(generate_random_string)}
    POSTGRES_PASSWORD=${POSTGRES_PASSWORD:-$(generate_random_string)}
    
    # Default values for other variables
    POSTGRES_USER=${POSTGRES_USER:-postgres}
    POSTGRES_DB=${POSTGRES_DB:-app}
    POSTGRES_PORT=${POSTGRES_PORT:-5432}
    
    # Admin user setup
    read -p "Enter admin email (default: admin@example.com): " FIRST_SUPERUSER
    FIRST_SUPERUSER=${FIRST_SUPERUSER:-admin@example.com}
    
    read -s -p "Enter admin password (default: generated): " FIRST_SUPERUSER_PASSWORD
    echo
    FIRST_SUPERUSER_PASSWORD=${FIRST_SUPERUSER_PASSWORD:-$(generate_random_string)}
    
    # Frontend host setup
    FRONTEND_HOST="https://dashboard.${DOMAIN}"
    
    # Email for Let's Encrypt
    read -p "Enter email for SSL certificates (default: admin@example.com): " EMAIL
    EMAIL=${EMAIL:-admin@example.com}
    
    # Create/update .env file
    cat > .env << EOF
DOMAIN=${DOMAIN}
ENVIRONMENT=${ENVIRONMENT}
STACK_NAME=${STACK_NAME}

# Backend
SECRET_KEY=${SECRET_KEY}
FIRST_SUPERUSER=${FIRST_SUPERUSER}
FIRST_SUPERUSER_PASSWORD=${FIRST_SUPERUSER_PASSWORD}
BACKEND_CORS_ORIGINS=["https://dashboard.${DOMAIN}"]
DOCKER_IMAGE_BACKEND=${STACK_NAME}-backend
FRONTEND_HOST=${FRONTEND_HOST}

# Frontend
DOCKER_IMAGE_FRONTEND=${STACK_NAME}-frontend

# Database
POSTGRES_SERVER=db
POSTGRES_USER=${POSTGRES_USER}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
POSTGRES_DB=${POSTGRES_DB}
POSTGRES_PORT=${POSTGRES_PORT}

# Tag
TAG=latest
EOF
    
    print_status "Environment configuration saved to .env"
}

setup_traefik_network() {
    print_status "Setting up Traefik network..."
    
    # Create traefik-public network if it doesn't exist
    if ! docker network ls | grep -q traefik-public; then
        docker network create traefik-public
    fi
}

setup_traefik() {
    print_status "Setting up Traefik..."
    
    # Create Traefik directory if it doesn't exist
    mkdir -p traefik
    
    # Generate Traefik password and create its .env file
    TRAEFIK_USER=${TRAEFIK_USER:-admin}
    TRAEFIK_PASSWORD=${TRAEFIK_PASSWORD:-$(generate_random_string)}
    HASHED_PASSWORD=$(openssl passwd -apr1 "$TRAEFIK_PASSWORD")
    
    # Create Traefik's .env file
    cat > traefik/.env << EOF
DOMAIN=${DOMAIN}
USERNAME=${TRAEFIK_USER}
PASSWORD=${TRAEFIK_PASSWORD}
HASHED_PASSWORD=${HASHED_PASSWORD}
EMAIL=${EMAIL}
EOF
    
    # Copy traefik configuration
    cp docker-compose.traefik.yml traefik/docker-compose.yml
    
    # Start Traefik if not already running
    if ! docker ps | grep -q traefik; then
        print_status "Starting Traefik with the following credentials:"
        echo "Username: $TRAEFIK_USER"
        echo "Password: $TRAEFIK_PASSWORD"
        (cd traefik && source .env && docker-compose up -d)
    else
        print_status "Traefik is already running"
    fi
}

deploy_stack() {
    print_status "Deploying application stack..."
    
    # Ensure we have the latest images
    docker-compose build
    
    # Deploy the stack
    docker-compose -f docker-compose.yml config > docker-stack.yml
    
    if command -v docker-auto-labels &> /dev/null; then
        docker-auto-labels docker-stack.yml
    fi
    
    if docker stack ls | grep -q ${STACK_NAME}; then
        print_warning "Updating existing stack: ${STACK_NAME}"
    else
        print_status "Creating new stack: ${STACK_NAME}"
    fi
    
    docker stack deploy -c docker-stack.yml --with-registry-auth "${STACK_NAME}"
}

check_deployment() {
    print_status "Checking deployment status..."
    
    # Wait for services to be running
    for service in $(docker stack services ${STACK_NAME} --format '{{.Name}}'); do
        print_status "Waiting for service $service to be ready..."
        until [ $(docker service ls --filter "name=${service}" --format "{{.Replicas}}") == "1/1" ]; do
            echo -n "."
            sleep 2
        done
        echo
    done
    
    print_status "Deployment completed successfully!"
    echo
    echo "Access your application at:"
    echo "Frontend: https://dashboard.${DOMAIN}"
    echo "API: https://api.${DOMAIN}"
    echo "Database Admin: https://adminer.${DOMAIN}"
    echo
    print_status "Initial admin credentials:"
    echo "Email: ${FIRST_SUPERUSER}"
    echo "Password: ${FIRST_SUPERUSER_PASSWORD}"
}

main() {
    print_status "Starting deployment process..."
    
    check_dependencies
    setup_environment
    setup_traefik_network
    setup_traefik
    deploy_stack
    check_deployment
}

main
