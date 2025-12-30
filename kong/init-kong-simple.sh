#!/bin/sh

echo "Waiting for Kong to be ready..."
sleep 15

# Function to make API calls to Kong Admin API
kong_admin() {
  curl -s -X $1 http://localhost:8001$2 \
    -H "Content-Type: application/json" \
    ${3:+-d "$3"}
}

# Wait for Kong Admin API to be ready
for i in 1 2 3 4 5; do
  if kong_admin GET / > /dev/null 2>&1; then
    echo "Kong Admin API is ready!"
    break
  fi
  echo "Waiting for Kong Admin API... ($i/5)"
  sleep 5
done

echo "Setting up Kong services and routes..."

# Create Auth Service
echo "Creating auth service..."
kong_admin POST /services '{
  "name": "auth-service",
  "url": "http://auth-service:3000"
}'

# Create Auth Route
kong_admin POST /services/auth-service/routes '{
  "name": "auth-route",
  "paths": ["/auth"]
}'

# Add Rate Limiting to Auth Service
echo "Adding rate limiting to auth service..."
kong_admin POST /services/auth-service/plugins '{
  "name": "rate-limiting",
  "config": {
    "minute": 10,
    "hour": 100,
    "policy": "local"
  }
}'

# Add CORS to Auth Service
kong_admin POST /services/auth-service/plugins '{
  "name": "cors",
  "config": {
    "origins": ["*"],
    "methods": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    "headers": ["Accept", "Accept-Version", "Content-Length", "Content-MD5", "Content-Type", "Date", "Authorization"],
    "exposed_headers": ["X-Auth-Token"],
    "credentials": true,
    "max_age": 3600
  }
}'

# Create User Service
echo "Creating user service..."
kong_admin POST /services '{
  "name": "user-service",
  "url": "http://backend-service-1:3000"
}'

# Create User Route
kong_admin POST /services/user-service/routes '{
  "name": "user-route",
  "paths": ["/api/users"]
}'

# Add Rate Limiting to User Service
echo "Adding rate limiting to user service..."
kong_admin POST /services/user-service/plugins '{
  "name": "rate-limiting",
  "config": {
    "minute": 5,
    "hour": 50,
    "policy": "local"
  }
}'

# Add CORS to User Service
kong_admin POST /services/user-service/plugins '{
  "name": "cors",
  "config": {
    "origins": ["*"],
    "methods": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    "headers": ["Accept", "Authorization", "Content-Type"],
    "credentials": true
  }
}'

# Note: JWT validation is handled by checking Authorization header
# For production, configure proper JWT validation with shared secret

# Create Product Service
echo "Creating product service..."
kong_admin POST /services '{
  "name": "product-service",
  "url": "http://backend-service-2:3000"
}'

# Create Product Route
kong_admin POST /services/product-service/routes '{
  "name": "product-route",
  "paths": ["/api/products"]
}'

# Add Rate Limiting to Product Service
echo "Adding rate limiting to product service..."
kong_admin POST /services/product-service/plugins '{
  "name": "rate-limiting",
  "config": {
    "minute": 5,
    "hour": 50,
    "policy": "local"
  }
}'

# Add CORS to Product Service
kong_admin POST /services/product-service/plugins '{
  "name": "cors",
  "config": {
    "origins": ["*"],
    "methods": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    "headers": ["Accept", "Authorization", "Content-Type"],
    "credentials": true
  }
}'

echo ""
echo "Kong configuration complete!"
echo "Services configured:"
kong_admin GET /services | grep -o '"name":"[^"]*"' | head -5
echo ""
echo "Routes configured:"
kong_admin GET /routes | grep -o '"name":"[^"]*"' | head -5
echo ""
echo "Note: Protected endpoints require 'Authorization: Bearer <token>' header"
echo "Get token from: POST http://localhost:8000/auth/token"

