# Quick Start Guide

## Prerequisites

- Docker and Docker Compose installed
- Ports 8000, 8001, 3000, 3001, 3002, 8080 available

## Start the Project

```bash
# Start all services
docker-compose up -d

# Wait 30-60 seconds for services to initialize
# Check status
docker-compose ps

# View logs
docker-compose logs -f
```

## Get an Access Token

```bash
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "password",
    "client_id": "demo-client",
    "client_secret": "demo-secret",
    "username": "demo",
    "password": "demo123"
  }'
```

Save the `access_token` from the response.

## Test Protected Endpoints

```bash
# Set your token
export TOKEN="your-token-here"

# Get users
curl -H "Authorization: Bearer $TOKEN" http://localhost:8000/api/users

# Get products
curl -H "Authorization: Bearer $TOKEN" http://localhost:8000/api/products
```

## Run Automated Tests

```bash
chmod +x test-api.sh
./test-api.sh
```

## Stop the Project

```bash
docker-compose down
```

## Troubleshooting

- **Services not starting**: Check `docker-compose logs`
- **Port conflicts**: Change ports in `docker-compose.yml`
- **Kong not ready**: Wait longer (Kong needs time to initialize)

For more details, see [README.md](README.md)

