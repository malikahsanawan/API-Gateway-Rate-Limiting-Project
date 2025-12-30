.PHONY: help start stop restart logs test clean build

help: ## Show this help message
	@echo "API Gateway & Rate Limiting - Makefile Commands"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

start: ## Start all services
	docker-compose up -d
	@echo "Waiting for services to start..."
	@sleep 15
	@echo "Services started! Use 'make logs' to view logs"

stop: ## Stop all services
	docker-compose down

restart: ## Restart all services
	docker-compose restart

logs: ## View logs from all services
	docker-compose logs -f

logs-kong: ## View Kong logs
	docker-compose logs -f kong

logs-auth: ## View Auth service logs
	docker-compose logs -f auth-service

logs-backend: ## View backend services logs
	docker-compose logs -f backend-service-1 backend-service-2

status: ## Check status of all services
	docker-compose ps

test: ## Run API tests
	chmod +x test-api.sh
	./test-api.sh

build: ## Rebuild all services
	docker-compose build --no-cache

clean: ## Stop and remove all containers, volumes, and networks
	docker-compose down -v
	@echo "Cleaned up all containers and volumes"

health: ## Check health of all services
	@echo "Checking service health..."
	@curl -s http://localhost:8001/ > /dev/null && echo "✓ Kong Admin API" || echo "✗ Kong Admin API"
	@curl -s http://localhost:3000/health > /dev/null && echo "✓ Auth Service" || echo "✗ Auth Service"
	@curl -s http://localhost:3001/health > /dev/null && echo "✓ User Service" || echo "✗ User Service"
	@curl -s http://localhost:3002/health > /dev/null && echo "✓ Product Service" || echo "✗ Product Service"

setup-kong: ## Manually setup Kong (if auto-setup failed)
	docker exec -it kong /init-kong.sh

