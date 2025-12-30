#!/bin/bash

# API Gateway & Rate Limiting Test Script
# This script tests all endpoints and functionality

echo "=========================================="
echo "API Gateway & Rate Limiting Test Script"
echo "=========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Base URLs
KONG_URL="http://localhost:8000"
KONG_ADMIN="http://localhost:8001"
AUTH_URL="http://localhost:3000"
ENVOY_URL="http://localhost:8080"

echo "Step 1: Checking service health..."
echo "-----------------------------------"

# Check Kong
echo -n "Kong Admin API: "
if curl -s -f "$KONG_ADMIN/" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
    echo "Make sure Kong is running: docker-compose ps"
    exit 1
fi

# Check Auth Service
echo -n "Auth Service: "
if curl -s -f "$AUTH_URL/health" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

# Check Backend Services
echo -n "User Service: "
if curl -s -f "http://localhost:3001/health" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo -n "Product Service: "
if curl -s -f "http://localhost:3002/health" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo ""
echo "Step 2: Testing OAuth2 Token Generation..."
echo "-------------------------------------------"

TOKEN_RESPONSE=$(curl -s -X POST "$KONG_URL/auth/token" \
  -H "Content-Type: application/json" \
  -d '{
    "grant_type": "password",
    "client_id": "demo-client",
    "client_secret": "demo-secret",
    "username": "demo",
    "password": "demo123",
    "scope": "read write"
  }')

if echo "$TOKEN_RESPONSE" | grep -q "access_token"; then
    echo -e "${GREEN}✓ Token generated successfully${NC}"
    TOKEN=$(echo "$TOKEN_RESPONSE" | grep -o '"access_token":"[^"]*' | cut -d'"' -f4)
    echo "Token: ${TOKEN:0:50}..."
    export TOKEN
else
    echo -e "${RED}✗ Token generation failed${NC}"
    echo "Response: $TOKEN_RESPONSE"
    exit 1
fi

echo ""
echo "Step 3: Testing Protected Endpoints (with token)..."
echo "---------------------------------------------------"

# Test User Service
echo -n "GET /api/users (with token): "
USER_RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$KONG_URL/api/users" \
  -H "Authorization: Bearer $TOKEN")
HTTP_CODE=$(echo "$USER_RESPONSE" | tail -n1)
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED (HTTP $HTTP_CODE)${NC}"
fi

# Test Product Service
echo -n "GET /api/products (with token): "
PRODUCT_RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$KONG_URL/api/products" \
  -H "Authorization: Bearer $TOKEN")
HTTP_CODE=$(echo "$PRODUCT_RESPONSE" | tail -n1)
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED (HTTP $HTTP_CODE)${NC}"
fi

echo ""
echo "Step 4: Testing Authentication (without token)..."
echo "--------------------------------------------------"

echo -n "GET /api/users (without token): "
NO_AUTH_RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$KONG_URL/api/users")
HTTP_CODE=$(echo "$NO_AUTH_RESPONSE" | tail -n1)
if [ "$HTTP_CODE" = "401" ] || [ "$HTTP_CODE" = "403" ]; then
    echo -e "${GREEN}✓ Correctly rejected (HTTP $HTTP_CODE)${NC}"
else
    echo -e "${YELLOW}⚠ Unexpected response (HTTP $HTTP_CODE)${NC}"
fi

echo ""
echo "Step 5: Testing Rate Limiting..."
echo "---------------------------------"

echo "Making 10 rapid requests to /api/users..."
RATE_LIMIT_HIT=false
for i in {1..10}; do
    RESPONSE=$(curl -s -w "\n%{http_code}" -X GET "$KONG_URL/api/users" \
      -H "Authorization: Bearer $TOKEN")
    HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
    
    if [ "$HTTP_CODE" = "429" ]; then
        RATE_LIMIT_HIT=true
        echo -e "${GREEN}✓ Rate limit triggered on request $i (HTTP 429)${NC}"
        break
    fi
done

if [ "$RATE_LIMIT_HIT" = false ]; then
    echo -e "${YELLOW}⚠ Rate limit not triggered (may need more requests)${NC}"
fi

echo ""
echo "Step 6: Testing Direct Service Access..."
echo "----------------------------------------"

echo -n "Auth Service (direct): "
if curl -s -f "$AUTH_URL/health" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo -n "User Service (direct): "
if curl -s -f "http://localhost:3001/api/users" > /dev/null; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo ""
echo "Step 7: Testing Kong Admin API..."
echo "---------------------------------"

echo -n "List Services: "
SERVICES=$(curl -s "$KONG_ADMIN/services")
if echo "$SERVICES" | grep -q "auth-service"; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo -n "List Routes: "
ROUTES=$(curl -s "$KONG_ADMIN/routes")
if echo "$ROUTES" | grep -q "auth-route"; then
    echo -e "${GREEN}✓ OK${NC}"
else
    echo -e "${RED}✗ FAILED${NC}"
fi

echo ""
echo "=========================================="
echo -e "${GREEN}Test Summary${NC}"
echo "=========================================="
echo "All critical tests completed!"
echo ""
echo "Next steps:"
echo "1. Access Kong Admin GUI: http://localhost:8002"
echo "2. View service logs: docker-compose logs -f"
echo "3. Test more endpoints using the token:"
echo "   export TOKEN=\"$TOKEN\""
echo "   curl -H \"Authorization: Bearer \$TOKEN\" $KONG_URL/api/users"
echo ""

