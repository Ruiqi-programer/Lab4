# 📋 Quick Reference Card - Microservices Lab 4

## 🚀 Start in 30 Seconds

```bash
docker-compose up -d    # Start services
./test.sh               # Run tests
./demo.sh               # Interactive demo
```

## 📁 What's Inside

```
microservices-lab/
├── order-service/        # Order management (Port 5000)
├── inventory-service/    # Inventory management (Port 5001)
├── k8s/                 # Kubernetes deployments
├── docker-compose.yml   # Docker orchestration
├── test.sh             # Automated tests
├── demo.sh             # Interactive demo
└── *.md                # 5 documentation files
```

## 🎯 Key Commands

### Health Check
```bash
curl localhost:5000/health  # Order Service
curl localhost:5001/health  # Inventory Service
```

### Create Order
```bash
curl -X POST localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{"product_id":"product-001","quantity":2,"customer_id":"test"}'
```

### View Inventory
```bash
curl localhost:5001/inventory
```

### List Orders
```bash
curl localhost:5000/orders
```

## 📖 Documentation Files

| File | Purpose | Lines |
|------|---------|-------|
| **README.md** | Main documentation | 553 |
| **QUICKSTART.md** | 3-step guide | 146 |
| **API-EXAMPLES.md** | API reference | 522 |
| **SUBMISSION.md** | Assignment summary | 370 |
| **PROJECT-COMPLETE.md** | Overview | 342 |

## 🏗️ Architecture

```
Client → Order Service (5000)
           ↓ Two-Phase Commit
         Inventory Service (5001)
```

**Pattern**: Reserve → Confirm (15-min timeout)

## ✅ Requirements Met

- ✅ 2 microservices (Order + Inventory)
- ✅ REST API communication
- ✅ Docker + Kubernetes ready
- ✅ 15 REST endpoints
- ✅ 20+ automated tests
- ✅ 4 ADRs documented
- ✅ 1900+ lines of docs

## 🧪 Test Products

- **product-001**: Laptop (100 units)
- **product-002**: Mouse (500 units)
- **product-003**: Keyboard (200 units)

## 🛑 Stop Services

```bash
docker-compose down              # Docker
kubectl delete -f k8s/          # Kubernetes
```

## 📊 Statistics

- **Code**: 629 lines (Python)
- **Tests**: 20+ scenarios
- **Docs**: 1900+ lines
- **Endpoints**: 15 APIs

## 🎓 Key Features

1. **Two-Phase Commit** - Prevents overselling
2. **Auto-Expiration** - 15-min reservation timeout
3. **Thread-Safe** - Concurrent operations safe
4. **Health Probes** - K8s liveness/readiness
5. **Error Handling** - Comprehensive validation

## 💡 Quick Troubleshooting

**Port in use?**
```bash
lsof -i :5000; lsof -i :5001
```

**Clean restart?**
```bash
docker-compose down -v
docker-compose up --build
```

## 📞 Need Help?

1. Check **README.md** for details
2. Try **QUICKSTART.md** first
3. Use **API-EXAMPLES.md** for testing
4. Review **demo.sh** for workflows

---

**Author**: Ruiqi Guo (24200827)  
**Course**: COMP41720 Distributed Systems  
**Date**: November 2024
