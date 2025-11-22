# Quick Start Guide

## 🚀 3-Step Deployment

### Step 1: Choose Your Deployment Method

#### Option A: Docker Compose (Recommended for Testing)
```bash
# Build and start
docker-compose up --build -d

# Wait 30 seconds for services to be healthy
sleep 30

# Test
./test.sh
```

#### Option B: Kubernetes (Production-like)
```bash
# Build images
docker build -t order-service:latest ./order-service
docker build -t inventory-service:latest ./inventory-service

# Deploy to Kubernetes
kubectl apply -f k8s/

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app=order-service --timeout=60s
kubectl wait --for=condition=ready pod -l app=inventory-service --timeout=60s

# Port forward
kubectl port-forward service/order-service 5000:5000 &
kubectl port-forward service/inventory-service 5001:5001 &

# Test
./test.sh
```

#### Option C: Local Python (Development)
```bash
# Terminal 1: Inventory Service
cd inventory-service
pip install -r requirements.txt
python app.py

# Terminal 2: Order Service
cd order-service
pip install -r requirements.txt
export INVENTORY_SERVICE_URL=http://localhost:5001
python app.py

# Terminal 3: Test
./test.sh
```

### Step 2: Verify Services

```bash
# Health checks
curl http://localhost:5000/health  # Order Service
curl http://localhost:5001/health  # Inventory Service

# Check inventory
curl http://localhost:5001/inventory
```

### Step 3: Create Your First Order

```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 2,
    "customer_id": "customer-123"
  }'
```

## 📊 Sample Products Available

- **product-001**: Laptop Computer (100 units)
- **product-002**: Wireless Mouse (500 units)
- **product-003**: Mechanical Keyboard (200 units)

## 🧪 Run Full Test Suite

```bash
chmod +x test.sh
./test.sh
```

## 🛑 Stop Services

### Docker Compose
```bash
docker-compose down
```

### Kubernetes
```bash
kubectl delete -f k8s/
# Kill port-forward processes
pkill -f "kubectl port-forward"
```

### Local Python
```bash
# Press Ctrl+C in each terminal
```

## 📖 Next Steps

- Read the full [README.md](README.md) for detailed documentation
- Review [Architectural Decisions](#architectural-decisions) in the main README
- Explore the API documentation for all endpoints
- Try scaling services in Kubernetes:
  ```bash
  kubectl scale deployment order-service --replicas=5
  kubectl scale deployment inventory-service --replicas=10
  ```

## ⚠️ Troubleshooting

**Port already in use?**
```bash
lsof -i :5000  # Check what's using port 5000
lsof -i :5001  # Check what's using port 5001
```

**Docker issues?**
```bash
docker-compose down -v
docker-compose up --build
```

**Kubernetes pods not starting?**
```bash
kubectl get pods
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

## 📞 Need Help?

Check the full documentation in [README.md](README.md) or review the source code comments.
