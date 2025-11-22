# Microservices Application - Lab 4

## Overview

This project implements a simple e-commerce microservices application consisting of two core services:

- **Order Service**: Manages order lifecycle (creation, retrieval, cancellation, completion)
- **Inventory Service**: Manages product inventory with reservation mechanism

## Architecture

### System Architecture Diagram

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │
       │ HTTP/REST
       │
       ▼
┌─────────────────────────────────────────┐
│         Order Service (Port 5000)       │
│  - Create orders                        │
│  - Get orders                           │
│  - Cancel orders                        │
│  - Complete orders                      │
└──────┬──────────────────────────────────┘
       │
       │ HTTP/REST
       │ Two-Phase Commit
       │
       ▼
┌─────────────────────────────────────────┐
│      Inventory Service (Port 5001)      │
│  - Manage inventory                     │
│  - Reserve inventory                    │
│  - Confirm reservations                 │
│  - Release inventory                    │
└─────────────────────────────────────────┘
```

### Communication Flow

#### Order Creation (Two-Phase Commit)
```
1. Client → Order Service: POST /orders
2. Order Service → Inventory Service: POST /inventory/reserve (Phase 1)
3. Inventory Service: Creates temporary reservation (15-min timeout)
4. Order Service: Creates order in "pending" status
5. Order Service → Inventory Service: POST /inventory/confirm (Phase 2)
6. Inventory Service: Confirms reservation (permanent deduction)
7. Order Service: Updates order to "confirmed" status
```

#### Order Cancellation
```
1. Client → Order Service: POST /orders/{id}/cancel
2. Order Service → Inventory Service: POST /inventory/release
3. Inventory Service: Releases inventory back
4. Order Service: Updates order to "cancelled" status
```

## Technology Stack

- **Programming Language**: Python 3.11
- **Web Framework**: Flask 3.0.0
- **Containerization**: Docker
- **Orchestration**: Kubernetes
- **Communication**: REST API (HTTP/JSON)
- **Storage**: In-memory (for demonstration)

## Project Structure

```
microservices-lab/
├── order-service/
│   ├── app.py              # Order service implementation
│   ├── Dockerfile          # Docker configuration
│   └── requirements.txt    # Python dependencies
├── inventory-service/
│   ├── app.py              # Inventory service implementation
│   ├── Dockerfile          # Docker configuration
│   └── requirements.txt    # Python dependencies
├── k8s/
│   ├── order-deployment.yaml      # Kubernetes deployment for Order Service
│   └── inventory-deployment.yaml  # Kubernetes deployment for Inventory Service
├── docker-compose.yml      # Docker Compose configuration
├── test.sh                 # Automated test script
└── README.md              # This file
```

## Setup and Deployment

### Prerequisites

- Python 3.11+
- Docker Desktop (with Kubernetes enabled)
- kubectl CLI tool
- curl (for testing)

### Option 1: Local Development (Without Docker)

#### Step 1: Install Dependencies

```bash
# Terminal 1 - Inventory Service
cd inventory-service
pip install -r requirements.txt
python app.py  # Runs on port 5001

# Terminal 2 - Order Service
cd order-service
pip install -r requirements.txt
export INVENTORY_SERVICE_URL=http://localhost:5001
python app.py  # Runs on port 5000
```

#### Step 2: Test Services

```bash
# Check health
curl http://localhost:5000/health
curl http://localhost:5001/health

# Get inventory
curl http://localhost:5001/inventory

# Create an order
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 2,
    "customer_id": "customer-123"
  }'
```

### Option 2: Docker Compose

#### Step 1: Build and Run

```bash
# Build and start services
docker-compose up --build

# Or run in detached mode
docker-compose up -d --build

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

#### Step 2: Test Services

```bash
# Run automated tests
./test.sh

# Or test manually
curl http://localhost:5000/health
curl http://localhost:5001/inventory
```

### Option 3: Kubernetes Deployment

#### Step 1: Build Docker Images

```bash
# Build Order Service image
cd order-service
docker build -t order-service:latest .

# Build Inventory Service image
cd ../inventory-service
docker build -t inventory-service:latest .

cd ..
```

#### Step 2: Deploy to Kubernetes

```bash
# Deploy Inventory Service
kubectl apply -f k8s/inventory-deployment.yaml

# Deploy Order Service
kubectl apply -f k8s/order-deployment.yaml

# Verify deployments
kubectl get deployments
kubectl get pods
kubectl get services
```

#### Step 3: Access Services

```bash
# Option A: Port forwarding (for testing)
kubectl port-forward service/order-service 5000:5000
kubectl port-forward service/inventory-service 5001:5001

# Option B: In another terminal
./test.sh

# Check pod logs
kubectl logs -l app=order-service
kubectl logs -l app=inventory-service
```

#### Step 4: Scale Services

```bash
# Scale Order Service to 3 replicas
kubectl scale deployment order-service --replicas=3

# Scale Inventory Service to 5 replicas
kubectl scale deployment inventory-service --replicas=5

# Verify scaling
kubectl get pods
```

#### Step 5: Cleanup

```bash
# Delete deployments
kubectl delete -f k8s/order-deployment.yaml
kubectl delete -f k8s/inventory-deployment.yaml

# Or delete all resources
kubectl delete deployment order-service inventory-service
kubectl delete service order-service inventory-service
```

## API Documentation

### Order Service API

#### Health Check
```
GET /health
Response: 200 OK
{
  "status": "healthy",
  "service": "order-service",
  "timestamp": "2024-11-20T10:30:00"
}
```

#### Create Order
```
POST /orders
Content-Type: application/json

Request:
{
  "product_id": "product-001",
  "quantity": 2,
  "customer_id": "customer-123"
}

Response: 201 Created
{
  "message": "Order created successfully",
  "order": {
    "order_id": "uuid",
    "customer_id": "customer-123",
    "product_id": "product-001",
    "quantity": 2,
    "status": "confirmed",
    "reservation_id": "uuid",
    "created_at": "2024-11-20T10:30:00",
    "updated_at": "2024-11-20T10:30:01"
  }
}
```

#### Get All Orders
```
GET /orders
GET /orders?customer_id=customer-123

Response: 200 OK
{
  "orders": [...],
  "count": 10
}
```

#### Get Specific Order
```
GET /orders/{order_id}

Response: 200 OK
{
  "order": {...}
}
```

#### Cancel Order
```
POST /orders/{order_id}/cancel

Response: 200 OK
{
  "message": "Order cancelled successfully",
  "order": {...}
}
```

#### Complete Order
```
POST /orders/{order_id}/complete

Response: 200 OK
{
  "message": "Order completed successfully",
  "order": {...}
}
```

### Inventory Service API

#### Health Check
```
GET /health
Response: 200 OK
```

#### Get All Inventory
```
GET /inventory

Response: 200 OK
{
  "inventory": [
    {
      "product_id": "product-001",
      "name": "Laptop Computer",
      "available_quantity": 100,
      "reserved_quantity": 0,
      "total_quantity": 100
    }
  ],
  "count": 3
}
```

#### Get Product Inventory
```
GET /inventory/{product_id}

Response: 200 OK
{
  "inventory": {...}
}
```

#### Reserve Inventory (Phase 1)
```
POST /inventory/reserve
Content-Type: application/json

Request:
{
  "product_id": "product-001",
  "quantity": 2,
  "order_id": "uuid"
}

Response: 200 OK
{
  "message": "Inventory reserved successfully",
  "reservation_id": "uuid",
  "expires_at": "2024-11-20T10:45:00"
}
```

#### Confirm Reservation (Phase 2)
```
POST /inventory/confirm
Content-Type: application/json

Request:
{
  "reservation_id": "uuid"
}

Response: 200 OK
{
  "message": "Reservation confirmed successfully",
  "reservation": {...}
}
```

#### Release Inventory
```
POST /inventory/release
Content-Type: application/json

Request:
{
  "product_id": "product-001",
  "quantity": 2
}

Response: 200 OK
{
  "message": "Inventory released successfully",
  "inventory": {...}
}
```

## Testing

### Automated Testing

```bash
# Make script executable
chmod +x test.sh

# Run all tests
./test.sh
```

### Manual Testing Examples

```bash
# 1. Check service health
curl http://localhost:5000/health
curl http://localhost:5001/health

# 2. View inventory
curl http://localhost:5001/inventory

# 3. Create an order
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 2,
    "customer_id": "customer-123"
  }'

# 4. Get all orders
curl http://localhost:5000/orders

# 5. Get orders for a customer
curl "http://localhost:5000/orders?customer_id=customer-123"

# 6. Cancel an order (replace {order_id})
curl -X POST http://localhost:5000/orders/{order_id}/cancel

# 7. Check reservations
curl http://localhost:5001/reservations
```

## Architectural Decisions

### ADR-001: Synchronous REST API Communication
**Decision**: Use synchronous REST API for inter-service communication  
**Rationale**: Immediate consistency required, moderate traffic (<1000 req/sec), simpler debugging  
**Trade-offs**: Tight coupling vs. consistency guarantees

### ADR-002: Two-Phase Commit Pattern
**Decision**: Implement Reserve → Confirm pattern with 15-minute timeout  
**Rationale**: Prevents overselling while handling partial failures  
**Trade-offs**: Eventual consistency (~1-2 sec window) vs. no external coordinator

### ADR-003: Service Boundary by Domain
**Decision**: Separate Order and Inventory services  
**Rationale**: Different scalability needs (10-50x during traffic spikes), independent failure domains  
**Trade-offs**: Operational complexity vs. resource optimization

### ADR-004: In-Memory Storage
**Decision**: Use in-memory storage for demonstration  
**Rationale**: Focus on architecture, zero configuration  
**Trade-offs**: Data loss on restart vs. simplicity (not production-ready)

## Key Features

✅ **Two-Phase Commit**: Ensures inventory consistency  
✅ **Automatic Expiration**: Reservations auto-expire after 15 minutes  
✅ **Thread-Safe**: Uses locks for concurrent inventory operations  
✅ **Health Checks**: Kubernetes-ready liveness/readiness probes  
✅ **Horizontal Scaling**: Stateless design enables multiple replicas  
✅ **Error Handling**: Comprehensive error responses with appropriate HTTP codes  
✅ **Service Discovery**: Kubernetes DNS-based discovery

## Known Limitations

⚠️ **In-Memory Storage**: Data lost on restart (use database for production)  
⚠️ **No Authentication**: Public endpoints (add OAuth/JWT for production)  
⚠️ **Single Region**: No geographic distribution  
⚠️ **Synchronous Communication**: Scalability ceiling ~1000 req/sec  
⚠️ **No Circuit Breaker**: Services can cascade failures

## Production Recommendations

1. **Persistence**: Replace in-memory storage with PostgreSQL + Redis
2. **Authentication**: Implement JWT/OAuth 2.0
3. **Circuit Breaker**: Add Resilience4j or similar
4. **API Gateway**: Introduce Kong or NGINX Ingress
5. **Observability**: Add Prometheus + Grafana + Jaeger
6. **Async Communication**: Consider RabbitMQ/Kafka for high throughput
7. **Database per Service**: Maintain separate databases

## Troubleshooting

### Services won't start
```bash
# Check if ports are in use
lsof -i :5000
lsof -i :5001

# Kill processes if needed
kill -9 <PID>
```

### Docker issues
```bash
# Remove old containers
docker-compose down -v

# Rebuild from scratch
docker-compose build --no-cache
```

### Kubernetes issues
```bash
# Check pod status
kubectl get pods
kubectl describe pod <pod-name>

# View logs
kubectl logs <pod-name>

# Delete and recreate
kubectl delete -f k8s/
kubectl apply -f k8s/
```

## License

This project is for educational purposes as part of COMP41720 Distributed Systems course.

## Author

Ruiqi Guo - Student Number: 24200827
