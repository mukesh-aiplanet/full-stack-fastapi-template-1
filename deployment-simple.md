# Simple One-Click Deployment

This guide explains how to deploy the full stack (backend, frontend, and database) using the simplified one-click deployment script.

## Prerequisites

- A server with Docker and Docker Compose installed
- Python 3 installed (for secure key generation)
- Basic command line tools: curl, openssl
- A domain name pointing to your server (optional, can use localhost for testing)

## Steps

1. Clone the repository to your server:
```bash
git clone <your-repository-url>
cd your-repository
```

2. Run the one-click deployment script:
```bash
./scripts/one-click-deploy.sh
```

3. Follow the interactive prompts to configure your deployment:
   - Domain name (default: localhost)
   - Environment type (production/staging)
   - Admin email and password (or use generated credentials)

The script will automatically:
- Generate secure keys for the application
- Set up the Traefik reverse proxy
- Configure SSL certificates
- Initialize the database
- Deploy the full application stack

## What Gets Deployed

- Frontend Dashboard: `https://dashboard.your-domain.com`
- Backend API: `https://api.your-domain.com`
- Database Admin Interface: `https://adminer.your-domain.com`

## Configuration

The script creates a `.env` file with all necessary configuration. You can modify this file before running the deployment script again to update your deployment.

Key configuration options:
- `DOMAIN`: Your domain name
- `ENVIRONMENT`: production or staging
- `FIRST_SUPERUSER`: Admin email
- `FIRST_SUPERUSER_PASSWORD`: Admin password
- `POSTGRES_PASSWORD`: Database password

## Updating the Deployment

To update your deployment with new code changes:

1. Pull the latest changes:
```bash
git pull
```

2. Run the deployment script again:
```bash
./scripts/one-click-deploy.sh
```

The script will detect the existing deployment and update it while preserving your configuration and data.

## Troubleshooting

If you encounter issues:

1. Check the Docker service logs:
```bash
docker service logs <stack-name>_backend
docker service logs <stack-name>_frontend
docker service logs <stack-name>_db
```

2. Verify services are running:
```bash
docker stack ps <stack-name>
```

3. Check Traefik logs for SSL/routing issues:
```bash
docker service logs traefik_traefik
```

## Notes

- For production deployments, always use a real domain name with proper DNS configuration
- The script generates secure random passwords by default
- All services are automatically configured with SSL certificates through Let's Encrypt
- Database data is persisted in a Docker volume
