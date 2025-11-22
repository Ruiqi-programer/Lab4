# Lab 4 Submission Summary
## COMP41720 Distributed Systems: Architectural Principles

**Student Name**: Ruiqi Guo  
**Student Number**: 24200827  
**Submission Date**: November 20, 2024

---

## 📦 Deliverables Checklist

### ✅ 1. Source Code Repository
**Location**: `/microservices-lab/`

**Contents**:
- ✅ Order Service (Flask application)
- ✅ Inventory Service (Flask application)
- ✅ Dockerfiles for both services
- ✅ Kubernetes deployment manifests
- ✅ Docker Compose configuration
- ✅ Test scripts and documentation

### ✅ 2. Lab Report
**Location**: See uploaded `Lab4_Ruiqi_Guo.docx`

**Report Sections**:
1. ✅ Introduction (Purpose, Tech Stack, Application Overview)
2. ✅ System Design & Architecture (Diagrams, Communication Flows, Docker/K8s configs)
3. ✅ Architectural Analysis (Granularity, Communication patterns, ADRs)
4. ✅ Conclusion (Key learnings and insights)

---

## 🏗️ Implementation Summary

### Services Implemented

#### 1. Order Service
- **Port**: 5000
- **Endpoints**:
  - `POST /orders` - Create new order
  - `GET /orders` - List all orders (with customer filter)
  - `GET /orders/{id}` - Get specific order
  - `POST /orders/{id}/cancel` - Cancel order
  - `POST /orders/{id}/complete` - Complete order
  - `GET /health` - Health check

#### 2. Inventory Service
- **Port**: 5001
- **Endpoints**:
  - `GET /inventory` - Get all inventory
  - `GET /inventory/{product_id}` - Get product inventory
  - `POST /inventory/reserve` - Reserve inventory (Phase 1)
  - `POST /inventory/confirm` - Confirm reservation (Phase 2)
  - `POST /inventory/release` - Release inventory
  - `POST /inventory/cancel` - Cancel reservation
  - `GET /reservations` - List active reservations
  - `GET /health` - Health check

### Key Features Implemented

✅ **Two-Phase Commit Pattern**
- Phase 1: Reserve inventory with temporary reservation
- Phase 2: Confirm or auto-expire (15-minute timeout)

✅ **Thread-Safe Inventory Management**
- Uses locks for concurrent operations
- Prevents race conditions and overselling

✅ **Kubernetes-Ready**
- Liveness and readiness probes
- Resource limits and requests
- Multiple replicas (2 per service)
- Service discovery via DNS

✅ **Error Handling**
- Comprehensive validation
- Appropriate HTTP status codes
- Detailed error messages
- Timeout handling

✅ **Health Monitoring**
- Periodic health checks
- Automatic expired reservation cleanup
- Service status reporting

---

## 📋 Architectural Decisions (ADRs)

### ADR-001: Synchronous REST API Communication
**Context**: Order creation requires immediate inventory verification  
**Decision**: Use synchronous REST API  
**Rationale**: Immediate consistency, moderate traffic (<1000 req/sec), simpler debugging  
**Trade-offs**: Tight coupling vs. strong consistency guarantees

### ADR-002: Two-Phase Commit for Inventory
**Context**: Need distributed transaction coordination without external coordinator  
**Decision**: Implement Reserve → Confirm pattern with auto-expiration  
**Rationale**: Prevents overselling, handles partial failures gracefully  
**Trade-offs**: Eventual consistency (~1-2 sec) vs. operational simplicity

### ADR-003: Service Separation by Domain
**Context**: Different operational characteristics for orders vs inventory  
**Decision**: Separate into two microservices  
**Rationale**: 10-50x scaling differential during traffic spikes, fault isolation  
**Trade-offs**: Operational complexity vs. resource optimization

### ADR-004: In-Memory Storage
**Context**: Laboratory demonstration focused on architecture  
**Decision**: Use in-memory storage  
**Rationale**: Zero configuration, fast iteration, focus on patterns  
**Trade-offs**: Data persistence vs. simplicity (not production-ready)

---

## 🎯 Requirements Met

### Technical Requirements
- ✅ Modern programming language: Python 3.11
- ✅ Two distinct microservices: Order + Inventory
- ✅ Inter-service communication: REST API with two-phase commit
- ✅ Dockerization: Both services containerized
- ✅ Kubernetes deployment: Deployments + Services configured
- ✅ Basic functionality: All CRUD operations implemented
- ✅ Code quality: Clean, well-structured, commented
- ✅ Setup instructions: Comprehensive README with 3 deployment options

### Architectural Requirements
- ✅ Well-defined service boundaries with justification
- ✅ Clear communication pattern implementation
- ✅ Deployment on Kubernetes (local or cloud)
- ✅ Architectural justification throughout
- ✅ Trade-off analysis for design decisions
- ✅ Documented ADRs for key decisions

---

## 📚 Documentation Provided

### Main Documentation
1. **README.md** - Comprehensive documentation (100+ lines)
   - Architecture overview
   - Technology stack
   - Setup instructions (3 deployment methods)
   - API documentation
   - Troubleshooting guide

2. **QUICKSTART.md** - 3-step deployment guide
   - Fast path to running system
   - Essential commands
   - Quick verification steps

3. **API-EXAMPLES.md** - Complete API reference
   - All endpoints with examples
   - Success and error scenarios
   - Complete workflows
   - Load testing examples

4. **Lab Report** (Lab4_Ruiqi_Guo.docx)
   - Detailed architectural analysis
   - Design justifications
   - Trade-off discussions
   - Key learnings

### Supporting Files
- `test.sh` - Automated test suite (20+ tests)
- `docker-compose.yml` - Docker orchestration
- `architecture-diagram.mermaid` - Visual architecture
- `.gitignore` - Clean repository

---

## 🧪 Testing

### Automated Test Suite
```bash
./test.sh
```

**Test Coverage**:
- ✅ Health checks (both services)
- ✅ Inventory queries
- ✅ Order creation (valid scenarios)
- ✅ Order creation (error scenarios)
- ✅ Order retrieval (all + filtered)
- ✅ Order cancellation
- ✅ Order completion
- ✅ Reservation management
- ✅ Concurrent operations

### Manual Testing
All endpoints can be tested via curl commands provided in API-EXAMPLES.md

---

## 🚀 How to Run

### Quick Start (Docker Compose)
```bash
cd microservices-lab
docker-compose up --build -d
sleep 30  # Wait for health checks
./test.sh
```

### Kubernetes Deployment
```bash
cd microservices-lab

# Build images
docker build -t order-service:latest ./order-service
docker build -t inventory-service:latest ./inventory-service

# Deploy
kubectl apply -f k8s/

# Wait for ready
kubectl wait --for=condition=ready pod -l app=order-service --timeout=60s
kubectl wait --for=condition=ready pod -l app=inventory-service --timeout=60s

# Access services
kubectl port-forward service/order-service 5000:5000 &
kubectl port-forward service/inventory-service 5001:5001 &

# Test
./test.sh
```

### Local Development
```bash
# Terminal 1
cd inventory-service
pip install -r requirements.txt
python app.py

# Terminal 2
cd order-service
pip install -r requirements.txt
export INVENTORY_SERVICE_URL=http://localhost:5001
python app.py

# Terminal 3
./test.sh
```

---

## 📊 Project Statistics

- **Total Files**: 15
- **Python Code**: ~800 lines (well-commented)
- **Configuration Files**: 5 (Docker, K8s, Compose)
- **Documentation**: 4 comprehensive guides
- **Test Cases**: 20+ automated tests
- **Endpoints**: 15 REST endpoints
- **Services**: 2 microservices
- **Deployment Options**: 3 (Local, Docker, K8s)

---

## 🎓 Key Learnings

1. **Architectural Decisions Are Contextual**
   - No "best practices", only "least worst trade-offs"
   - Quantitative metrics drive decisions (10-50x scaling differential)

2. **Distributed Transactions Require Creativity**
   - Two-phase commit provides "good enough" consistency
   - Auto-expiration eliminates manual cleanup

3. **Communication Patterns Have Fundamental Trade-offs**
   - Synchronous: Immediate consistency, tight coupling, scalability ceiling
   - Appropriate for moderate traffic with strong consistency needs

4. **Container Orchestration Enables Microservices**
   - Kubernetes abstracts infrastructure concerns
   - Service discovery, health checks, scaling become manageable

5. **Microservices Add Operational Complexity**
   - Justified when scaling needs differ by 10x+
   - Network latency and distributed failures must be handled

---

## ⚠️ Known Limitations & Production Recommendations

### Current Limitations
- In-memory storage (data lost on restart)
- No authentication/authorization
- Synchronous communication only
- No circuit breaker pattern
- Single region deployment

### Production Path
1. Add PostgreSQL + Redis for persistence
2. Implement JWT/OAuth authentication
3. Add circuit breaker (Resilience4j)
4. Introduce API Gateway (Kong/NGINX)
5. Add observability (Prometheus/Grafana/Jaeger)
6. Consider async messaging (RabbitMQ/Kafka) for high throughput
7. Implement database per service pattern

---

## 📦 Submission Contents

```
microservices-lab/
├── order-service/
│   ├── app.py
│   ├── Dockerfile
│   └── requirements.txt
├── inventory-service/
│   ├── app.py
│   ├── Dockerfile
│   └── requirements.txt
├── k8s/
│   ├── order-deployment.yaml
│   └── inventory-deployment.yaml
├── docker-compose.yml
├── test.sh
├── README.md
├── QUICKSTART.md
├── API-EXAMPLES.md
├── architecture-diagram.mermaid
└── .gitignore
```

---

## ✅ Verification Checklist

- [x] Source code compiles/runs without errors
- [x] All services can be started successfully
- [x] Docker containers build successfully
- [x] Kubernetes deployment succeeds
- [x] Health checks pass
- [x] Order creation works end-to-end
- [x] Two-phase commit pattern functions correctly
- [x] Inventory management prevents overselling
- [x] Error handling works as expected
- [x] Documentation is comprehensive and clear
- [x] Test suite runs successfully
- [x] Code is well-commented and readable

---

## 📞 Contact Information

**Student**: Ruiqi Guo  
**Student ID**: 24200827  
**Email**: ruiqi.guo@ucdconnect.ie

---

## 🙏 Acknowledgments

This implementation demonstrates the practical application of distributed systems principles covered in COMP41720, including:
- Microservices architectural patterns
- Service boundary design
- Inter-service communication strategies
- Containerization and orchestration
- Trade-off analysis and architectural decision-making

The focus was on understanding the "why" behind architectural choices, not just the "how" of implementation.

---

**End of Submission Summary**
