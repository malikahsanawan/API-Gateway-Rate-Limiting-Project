# API Gateway & Rate Limiting Project

A complete API Gateway solution with rate limiting and OAuth2 authentication using Kong and Envoy Gateway.

## Architecture

```
Clients → Kong/Envoy → Rate Limit → Auth → Backend Services
```

### Components

- **Kong API Gateway**: Primary API gateway with built-in rate limiting and JWT authentication
- **Envoy Gateway**: Alternative API gateway solution
- **OAuth2 Auth Service**: Authentication and authorization service
- **Backend Services**: Two mock backend services (User Service & Product Service)
- **PostgreSQL**: Database for Kong
- **Redis**: Cache and rate limiting storage

## Prerequisites

Before you begin, ensure you have the following installed:

- **Docker** (version 20.10 or higher)
- **Docker Compose** (version 2.0 or higher)
- **curl** (for testing API endpoints)
- **Basic knowledge of REST APIs**

### Installing Docker

#### Linux
```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install docker.io docker-compose-plugin

# Start Docker service
sudo systemctl start docker
sudo systemctl enable docker
```

#### macOS
Download and install [Docker Desktop for Mac](https://www.docker.com/products/docker-desktop)

#### Windows
Download and install [Docker Desktop for Windows](https://www.docker.com/products/docker-desktop)

## Quick Start Guide

### Step 1: Clone or Navigate to Project

```bash
cd /home/champ/site/folder-24
```

### Step 2: Start All Services

```bash
docker-compose up -d
```

This command will:
- Pull required Docker images
- Start all services in the background
- Set up networking between services

### Step 3: Wait for Services to Start

Wait about 30-60 seconds for all services to initialize. Check service status:

```bash
docker-compose ps
```

All services should show "Up" status.

### Step 4: Verify Services

Check if services are running:

```bash
# Check Kong
curl http://localhost:8001/

# Check Auth Service
curl http://localhost:3000/health

# Check User Service
curl http://localhost:3001/health

# Check Product Service
curl http://localhost:3002/health
```

### Step 5: Run Automated Tests

Run the test script to verify everything is working:

```bash
chmod +x test-api.sh
./test-api.sh
```

Or use the Makefile:

```bash
make test
```

## API Endpoints

### Kong API Gateway (Port 8000)

Kong acts as the main entry point for all API requests.

#### Authentication Endpoint (No Auth Required)
```bash
# Get OAuth2 Token
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "password",
    "client_id": "demo-client",
    "client_secret": "demo-secret",
    "username": "demo",
    "password": "demo123",
    "scope": "read write"
  }'
```

**Response:**
```json
{
  "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "token_type": "Bearer",
  "expires_in": 3600,
  "scope": "read write"
}
```

#### Protected Endpoints (Require JWT Token)

Save the access token from above:
```bash
export TOKEN="your-access-token-here"
```

**Note:** The token is a JWT that must be included in the Authorization header as a Bearer token.

**User Service:**
```bash
# Get all users
curl -X GET http://localhost:8000/api/users \
  -H "Authorization: Bearer $TOKEN"

# Get user by ID
curl -X GET http://localhost:8000/api/users/1 \
  -H "Authorization: Bearer $TOKEN"

# Create user
curl -X POST http://localhost:8000/api/users \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "New User",
    "email": "newuser@example.com",
    "role": "user"
  }'
```

**Product Service:**
```bash
# Get all products
curl -X GET http://localhost:8000/api/products \
  -H "Authorization: Bearer $TOKEN"

# Get product by ID
curl -X GET http://localhost:8000/api/products/1 \
  -H "Authorization: Bearer $TOKEN"

# Create product
curl -X POST http://localhost:8000/api/products \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "New Product",
    "price": 99.99,
    "category": "Electronics",
    "stock": 10
  }'
```

### Envoy Gateway (Port 8080)

Alternative gateway (currently configured for basic routing):

```bash
# Auth service through Envoy
curl http://localhost:8080/auth/health

# User service through Envoy
curl http://localhost:8080/api/users

# Product service through Envoy
curl http://localhost:8080/api/products
```

### Direct Service Access (For Testing)

**Auth Service (Port 3000):**
```bash
curl http://localhost:3000/health
```

**User Service (Port 3001):**
```bash
curl http://localhost:3001/api/users
```

**Product Service (Port 3002):**
```bash
curl http://localhost:3002/api/products
```

## Rate Limiting

Kong implements rate limiting on all routes:

- **Auth Service**: 10 requests per minute, 100 per hour
- **User Service**: 5 requests per minute, 50 per hour
- **Product Service**: 5 requests per minute, 50 per hour

### Testing Rate Limits

Try making multiple rapid requests:

```bash
# This will eventually return 429 Too Many Requests
for i in {1..20}; do
  curl -X GET http://localhost:8000/api/users \
    -H "Authorization: Bearer $TOKEN"
  echo ""
done
```

## Kong Admin API

Kong provides an Admin API for management:

```bash
# Get Kong status
curl http://localhost:8001/

# List services
curl http://localhost:8001/services

# List routes
curl http://localhost:8001/routes

# List consumers
curl http://localhost:8001/consumers

# Kong Admin GUI (Browser)
# Open: http://localhost:8002
```

## Authentication Flow

### 1. Get JWT Token (Password Grant)

```bash
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "password",
    "client_id": "demo-client",
    "client_secret": "demo-secret",
    "username": "demo",
    "password": "demo123",
    "scope": "read write"
  }'
```

**Default Credentials:**
- Username: `demo`
- Password: `demo123`
- Client ID: `demo-client`
- Client Secret: `demo-secret`

### 2. Get JWT Token (Client Credentials Grant)

```bash
curl -X POST http://localhost:8000/auth/token \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "client_credentials",
    "client_id": "demo-client",
    "client_secret": "demo-secret",
    "scope": "read write"
  }'
```

### 3. Using the JWT Token

Include the token in the Authorization header as a Bearer token:

```bash
export TOKEN="your-jwt-token-here"
curl -X GET http://localhost:8000/api/users \
  -H "Authorization: Bearer $TOKEN"
```

**Token Expiration:** Tokens expire after 1 hour (3600 seconds). Request a new token when expired.

## Project Structure

```
folder-24/
├── docker-compose.yml          # Main orchestration file
├── .env.example                # Environment variables template
├── .gitignore                  # Git ignore file
├── README.md                   # This file
│
├── kong/
│   └── kong.yml               # Kong declarative configuration
│
├── envoy/
│   └── envoy.yaml             # Envoy Gateway configuration
│
├── auth-service/
│   ├── Dockerfile             # Auth service Docker image
│   ├── package.json           # Node.js dependencies
│   └── server.js              # OAuth2 authentication service
│
└── backend-services/
    ├── service1/
    │   ├── Dockerfile         # User service Docker image
    │   ├── package.json       # Node.js dependencies
    │   └── server.js          # User service implementation
    │
    └── service2/
        ├── Dockerfile         # Product service Docker image
        ├── package.json       # Node.js dependencies
        └── server.js          # Product service implementation
```

## Common Commands

### Using Makefile (Recommended)

```bash
make start      # Start all services
make stop       # Stop all services
make restart    # Restart all services
make logs       # View all logs
make logs-kong  # View Kong logs only
make test       # Run API tests
make health     # Check service health
make clean      # Remove all containers and volumes
make help       # Show all available commands
```

### Using Docker Compose Directly

```bash
# Start Services
docker-compose up -d

# Stop Services
docker-compose down

# View Logs
docker-compose logs -f                    # All services
docker-compose logs -f kong               # Kong only
docker-compose logs -f auth-service       # Auth service only
docker-compose logs -f backend-service-1  # User service only

# Restart a Service
docker-compose restart kong

# Rebuild Services
docker-compose up -d --build

# Check Service Status
docker-compose ps

# Clean Up (Remove containers and volumes)
docker-compose down -v
```

## Troubleshooting

### Services Not Starting

1. **Check Docker is running:**
   ```bash
   docker ps
   ```

2. **Check port availability:**
   ```bash
   # Check if ports are in use
   netstat -tuln | grep -E '8000|8001|3000|3001|3002'
   ```

3. **View service logs:**
   ```bash
   docker-compose logs [service-name]
   ```

### Kong Not Responding

1. **Wait for Kong database to initialize** (can take 30-60 seconds)
2. **Check Kong logs:**
   ```bash
   docker-compose logs kong
   ```
3. **Verify Kong is ready:**
   ```bash
   curl http://localhost:8001/
   ```

### Authentication Issues

1. **Verify token is valid:**
   ```bash
   curl -X POST http://localhost:3000/auth/validate \
     -H "Authorization: Bearer YOUR_TOKEN"
   ```

2. **Check token expiration** (tokens expire after 1 hour)

3. **Verify client credentials:**
   - Client ID: `demo-client`
   - Client Secret: `demo-secret`

### Rate Limit Issues

If you're getting 429 errors:
- Wait for the rate limit window to reset
- Reduce request frequency
- Adjust rate limits in `kong/kong.yml`

## Configuration

### Modifying Rate Limits

Edit `kong/kong.yml`:

```yaml
plugins:
  - name: rate-limiting
    config:
      minute: 10    # Requests per minute
      hour: 100     # Requests per hour
      policy: local
```

### Adding New Services

1. Create service directory in `backend-services/`
2. Add service to `docker-compose.yml`
3. Add route in `kong/kong.yml`
4. Rebuild: `docker-compose up -d --build`

### Changing OAuth2 Settings

Edit `auth-service/server.js` or use environment variables in `docker-compose.yml`.

## Security Notes

⚠️ **Important for Production:**

1. **Change default credentials:**
   - Update `JWT_SECRET` in environment variables
   - Change `CLIENT_ID` and `CLIENT_SECRET`
   - Use strong, randomly generated secrets

2. **Use HTTPS:**
   - Configure SSL certificates for Kong
   - Use TLS for all service communication

3. **Database Security:**
   - Use strong PostgreSQL passwords
   - Restrict database access

4. **Rate Limiting:**
   - Adjust rate limits based on your needs
   - Consider using Redis for distributed rate limiting

5. **CORS Configuration:**
   - Restrict CORS origins to specific domains
   - Remove wildcard (`*`) in production

## Testing Checklist

- [x] All services start successfully
- [x] Health checks return 200 OK
- [x] OAuth2 token generation works
- [x] Protected endpoints require authentication
- [x] Rate limiting is enforced
- [x] CORS headers are present
- [x] Backend services respond correctly

## Next Steps

1. **Add more backend services**
2. **Implement request/response logging**
3. **Add monitoring and metrics** (Prometheus, Grafana)
4. **Set up CI/CD pipeline**
5. **Add API documentation** (Swagger/OpenAPI)
6. **Implement request tracing**
7. **Add load balancing**

## Support

For issues or questions:
1. Check the logs: `docker-compose logs`
2. Verify service health: `curl http://localhost:PORT/health`
3. Review configuration files
4. Check Docker resources: `docker stats`

## License

MIT License - Feel free to use this project for learning and development.

---

**Happy API Gateway Building! 🚀**

