# PowerShell脚本 - 一键启动微服务
# 使用方法: 右键 -> 使用PowerShell运行

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Microservices Lab - PowerShell启动" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 检查Python
Write-Host "[检查] Python版本..." -ForegroundColor Yellow
try {
    $pythonVersion = python --version 2>&1
    Write-Host "✓ $pythonVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ 未安装Python，请从 https://www.python.org/downloads/ 下载" -ForegroundColor Red
    Read-Host "按Enter退出"
    exit 1
}

Write-Host ""
Write-Host "[步骤1] 安装依赖..." -ForegroundColor Yellow

# 安装inventory-service依赖
Write-Host "安装Inventory Service依赖..." -ForegroundColor Gray
Set-Location inventory-service
pip install -q -r requirements.txt
if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ 依赖安装失败" -ForegroundColor Red
    Read-Host "按Enter退出"
    exit 1
}
Write-Host "✓ Inventory Service依赖安装完成" -ForegroundColor Green
Set-Location ..

# 安装order-service依赖
Write-Host "安装Order Service依赖..." -ForegroundColor Gray
Set-Location order-service
pip install -q -r requirements.txt
if ($LASTEXITCODE -ne 0) {
    Write-Host "✗ 依赖安装失败" -ForegroundColor Red
    Read-Host "按Enter退出"
    exit 1
}
Write-Host "✓ Order Service依赖安装完成" -ForegroundColor Green
Set-Location ..

Write-Host ""
Write-Host "[步骤2] 启动服务..." -ForegroundColor Yellow

# 启动Inventory Service
Write-Host "启动Inventory Service (端口5001)..." -ForegroundColor Gray
$inventoryJob = Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$PWD\inventory-service'; python app.py" -PassThru
Start-Sleep -Seconds 3
Write-Host "✓ Inventory Service已启动 (PID: $($inventoryJob.Id))" -ForegroundColor Green

# 启动Order Service
Write-Host "启动Order Service (端口5000)..." -ForegroundColor Gray
$env:INVENTORY_SERVICE_URL = "http://localhost:5001"
$orderJob = Start-Process powershell -ArgumentList "-NoExit", "-Command", "`$env:INVENTORY_SERVICE_URL='http://localhost:5001'; cd '$PWD\order-service'; python app.py" -PassThru
Write-Host "✓ Order Service已启动 (PID: $($orderJob.Id))" -ForegroundColor Green

Write-Host ""
Write-Host "等待服务启动完成..." -ForegroundColor Gray
Start-Sleep -Seconds 10

Write-Host ""
Write-Host "[步骤3] 测试服务..." -ForegroundColor Yellow

# 测试健康检查
Write-Host "测试Inventory Service..." -ForegroundColor Gray
try {
    $inventoryHealth = Invoke-RestMethod -Uri "http://localhost:5001/health" -TimeoutSec 5
    Write-Host "✓ Inventory Service健康: $($inventoryHealth.status)" -ForegroundColor Green
} catch {
    Write-Host "✗ Inventory Service未响应" -ForegroundColor Red
}

Write-Host "测试Order Service..." -ForegroundColor Gray
try {
    $orderHealth = Invoke-RestMethod -Uri "http://localhost:5000/health" -TimeoutSec 5
    Write-Host "✓ Order Service健康: $($orderHealth.status)" -ForegroundColor Green
} catch {
    Write-Host "✗ Order Service未响应" -ForegroundColor Red
}

# 显示库存
Write-Host ""
Write-Host "[信息] 当前库存:" -ForegroundColor Yellow
try {
    $inventory = Invoke-RestMethod -Uri "http://localhost:5001/inventory" -TimeoutSec 5
    $inventory.inventory | ForEach-Object {
        Write-Host "  - $($_.name) (ID: $($_.product_id)): $($_.available_quantity) 可用" -ForegroundColor Cyan
    }
} catch {
    Write-Host "✗ 无法获取库存信息" -ForegroundColor Red
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  服务运行中" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "服务URL:" -ForegroundColor Yellow
Write-Host "  Order Service:     http://localhost:5000" -ForegroundColor Cyan
Write-Host "  Inventory Service: http://localhost:5001" -ForegroundColor Cyan
Write-Host ""
Write-Host "测试命令:" -ForegroundColor Yellow
Write-Host "  查看健康状态: curl http://localhost:5000/health" -ForegroundColor Gray
Write-Host "  查看库存:     curl http://localhost:5001/inventory" -ForegroundColor Gray
Write-Host "  运行测试:     bash test.sh" -ForegroundColor Gray
Write-Host "  运行演示:     bash demo.sh" -ForegroundColor Gray
Write-Host ""
Write-Host "创建订单示例:" -ForegroundColor Yellow
Write-Host '  curl -X POST http://localhost:5000/orders -H "Content-Type: application/json" -d "{\"product_id\":\"product-001\",\"quantity\":2,\"customer_id\":\"test\"}"' -ForegroundColor Gray
Write-Host ""
Write-Host "关闭服务: 关闭两个PowerShell窗口" -ForegroundColor Yellow
Write-Host ""
Read-Host "按Enter退出此窗口(服务继续运行)"
