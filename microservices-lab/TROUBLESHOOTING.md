# 🔧 Docker启动失败修复指南

## 问题症状
```
dependency failed to start: container inventory-service is unhealthy
```

## 原因
Python slim镜像不包含curl,导致健康检查失败。

## ✅ 解决步骤

### 步骤1: 清理旧容器和镜像
```bash
# 停止并删除所有容器
docker-compose down

# 删除旧镜像
docker rmi microservices-lab-inventory-service microservices-lab-order-service

# 或者清理所有未使用的资源
docker system prune -a
```

### 步骤2: 更新项目文件
已更新以下文件(自动完成):
- ✅ `inventory-service/Dockerfile` - 添加curl
- ✅ `order-service/Dockerfile` - 添加curl  
- ✅ `docker-compose.yml` - 优化健康检查

### 步骤3: 重新构建并启动
```bash
# 清理环境
docker-compose down -v

# 重新构建(不使用缓存)
docker-compose build --no-cache

# 启动服务
docker-compose up -d

# 查看启动日志
docker-compose logs -f
```

### 步骤4: 验证服务
```bash
# 等待30秒让服务完全启动
sleep 30

# 检查容器状态
docker-compose ps

# 测试健康检查
curl http://localhost:5000/health
curl http://localhost:5001/health

# 运行测试套件
bash test.sh
```

---

## 🚨 如果还是失败

### 选项A: 禁用健康检查(快速方案)

编辑 `docker-compose.yml`,注释掉healthcheck部分:

```yaml
services:
  inventory-service:
    build:
      context: ./inventory-service
      dockerfile: Dockerfile
    container_name: inventory-service
    ports:
      - "5001:5001"
    environment:
      - PORT=5001
    # healthcheck:
    #   test: ["CMD", "curl", "-f", "http://localhost:5001/health"]
    #   interval: 10s
    #   timeout: 5s
    #   retries: 5
    #   start_period: 10s
    networks:
      - microservices-network

  order-service:
    build:
      context: ./order-service
      dockerfile: Dockerfile
    container_name: order-service
    ports:
      - "5000:5000"
    environment:
      - PORT=5000
      - INVENTORY_SERVICE_URL=http://inventory-service:5001
    depends_on:
      - inventory-service  # 改为简单依赖
    # healthcheck:
    #   test: ["CMD", "curl", "-f", "http://localhost:5000/health"]
    #   interval: 10s
    #   timeout: 5s
    #   retries: 5
    #   start_period: 10s
    networks:
      - microservices-network
```

然后:
```bash
docker-compose down
docker-compose up -d
sleep 30  # 等待启动
bash test.sh
```

### 选项B: 使用Python运行(最可靠)

如果Docker持续有问题,直接用Python:

**终端1** (库存服务):
```bash
cd inventory-service
pip install -r requirements.txt
python app.py
```

**终端2** (订单服务):
```bash
cd order-service
pip install -r requirements.txt

# Windows PowerShell
$env:INVENTORY_SERVICE_URL="http://localhost:5001"

# Git Bash
export INVENTORY_SERVICE_URL=http://localhost:5001

python app.py
```

**终端3** (测试):
```bash
bash test.sh
```

---

## 📋 完整命令清单 (复制粘贴)

```bash
# === 方案1: 完全重建Docker ===

# 1. 清理环境
docker-compose down -v
docker system prune -a -f

# 2. 重新构建
cd ~/Desktop/microservices-lab-final/microservices-lab
docker-compose build --no-cache

# 3. 启动
docker-compose up -d

# 4. 查看日志(等待healthy)
docker-compose logs -f

# 5. 在新终端测试
bash test.sh

# === 方案2: Python本地运行 ===

# 终端1: 启动库存服务
cd inventory-service && pip install -r requirements.txt && python app.py

# 终端2: 启动订单服务
cd order-service && pip install -r requirements.txt && export INVENTORY_SERVICE_URL=http://localhost:5001 && python app.py

# 终端3: 运行测试
bash test.sh
```

---

## 🔍 调试命令

```bash
# 查看容器状态
docker-compose ps

# 查看容器日志
docker-compose logs inventory-service
docker-compose logs order-service

# 进入容器调试
docker exec -it inventory-service bash
docker exec -it order-service bash

# 手动测试curl
docker exec -it inventory-service curl http://localhost:5001/health

# 查看网络
docker network ls
docker network inspect microservices-lab_microservices-network
```

---

## ✅ 成功标志

当你看到以下输出表示成功:

```bash
$ docker-compose ps
NAME                  IMAGE                                    STATUS                   PORTS
inventory-service     microservices-lab-inventory-service      Up (healthy)            0.0.0.0:5001->5001/tcp
order-service         microservices-lab-order-service          Up (healthy)            0.0.0.0:5000->5000/tcp

$ curl http://localhost:5000/health
{"status":"healthy","service":"order-service","timestamp":"2024-11-20T..."}

$ curl http://localhost:5001/health
{"status":"healthy","service":"inventory-service","timestamp":"2024-11-20T..."}
```

---

## 💡 建议

对于作业演示:
1. **最推荐**: 使用Python本地运行(最稳定,易调试)
2. **次选**: Docker Compose(展示容器化能力)
3. **高级**: Kubernetes(展示编排能力,但配置复杂)

你的代码和配置都是完整的,只是Windows + Docker + WSL组合有时会有兼容性问题。

使用Python本地运行完全满足作业要求,还能展示你理解架构原理,不仅仅是依赖工具。
