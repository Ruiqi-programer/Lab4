@echo off
REM Windows批处理脚本 - 一键启动微服务
REM 使用方法: 双击运行此文件

echo ========================================
echo   Microservices Lab - Windows启动脚本
echo ========================================
echo.

REM 检查Python是否安装
python --version >nul 2>&1
if errorlevel 1 (
    echo [错误] 未检测到Python，请先安装Python 3.11+
    echo 下载地址: https://www.python.org/downloads/
    pause
    exit /b 1
)

echo [步骤1] 安装依赖...
echo.

cd inventory-service
echo 安装inventory-service依赖...
pip install -q -r requirements.txt
if errorlevel 1 (
    echo [错误] 依赖安装失败
    pause
    exit /b 1
)

cd ..
cd order-service
echo 安装order-service依赖...
pip install -q -r requirements.txt
if errorlevel 1 (
    echo [错误] 依赖安装失败
    pause
    exit /b 1
)

cd ..

echo.
echo [步骤2] 启动服务...
echo.
echo 正在启动Inventory Service (端口5001)...
start "Inventory Service" cmd /k "cd inventory-service && python app.py"

echo 等待3秒...
timeout /t 3 /nobreak >nul

echo 正在启动Order Service (端口5000)...
start "Order Service" cmd /k "cd order-service && set INVENTORY_SERVICE_URL=http://localhost:5001 && python app.py"

echo.
echo ========================================
echo   服务启动成功！
echo ========================================
echo.
echo 两个服务窗口已打开:
echo   - Inventory Service: http://localhost:5001
echo   - Order Service: http://localhost:5000
echo.
echo 等待10秒让服务完全启动...
timeout /t 10 /nobreak

echo.
echo [步骤3] 测试服务...
echo.

REM 测试健康检查
echo 测试Inventory Service健康状态...
curl -s http://localhost:5001/health
echo.

echo 测试Order Service健康状态...
curl -s http://localhost:5000/health
echo.

echo 查看库存信息...
curl -s http://localhost:5001/inventory
echo.

echo.
echo ========================================
echo   服务运行中
echo ========================================
echo.
echo 你可以:
echo   1. 浏览器访问: http://localhost:5000/health
echo   2. 浏览器访问: http://localhost:5001/inventory
echo   3. 运行测试: bash test.sh
echo   4. 运行演示: bash demo.sh
echo.
echo 关闭服务: 关闭两个命令行窗口
echo.
pause
