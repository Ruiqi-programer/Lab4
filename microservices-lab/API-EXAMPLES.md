# API Examples Collection

## Table of Contents
1. [Order Service Examples](#order-service-examples)
2. [Inventory Service Examples](#inventory-service-examples)
3. [Complete Workflows](#complete-workflows)
4. [Error Scenarios](#error-scenarios)

---

## Order Service Examples

### 1. Health Check
```bash
curl -X GET http://localhost:5000/health
```

**Expected Response:**
```json
{
  "status": "healthy",
  "service": "order-service",
  "timestamp": "2024-11-20T10:30:00.000000"
}
```

### 2. Create Order - Success
```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 2,
    "customer_id": "customer-123"
  }'
```

**Expected Response (201 Created):**
```json
{
  "message": "Order created successfully",
  "order": {
    "order_id": "550e8400-e29b-41d4-a716-446655440000",
    "customer_id": "customer-123",
    "product_id": "product-001",
    "quantity": 2,
    "status": "confirmed",
    "reservation_id": "660e8400-e29b-41d4-a716-446655440001",
    "created_at": "2024-11-20T10:30:00.000000",
    "updated_at": "2024-11-20T10:30:01.500000"
  }
}
```

### 3. Get All Orders
```bash
curl -X GET http://localhost:5000/orders
```

**Expected Response:**
```json
{
  "orders": [
    {
      "order_id": "550e8400-e29b-41d4-a716-446655440000",
      "customer_id": "customer-123",
      "product_id": "product-001",
      "quantity": 2,
      "status": "confirmed",
      "created_at": "2024-11-20T10:30:00.000000"
    }
  ],
  "count": 1
}
```

### 4. Get Orders by Customer
```bash
curl -X GET "http://localhost:5000/orders?customer_id=customer-123"
```

### 5. Get Specific Order
```bash
ORDER_ID="550e8400-e29b-41d4-a716-446655440000"
curl -X GET http://localhost:5000/orders/$ORDER_ID
```

### 6. Complete Order
```bash
ORDER_ID="550e8400-e29b-41d4-a716-446655440000"
curl -X POST http://localhost:5000/orders/$ORDER_ID/complete
```

**Expected Response:**
```json
{
  "message": "Order completed successfully",
  "order": {
    "order_id": "550e8400-e29b-41d4-a716-446655440000",
    "status": "completed",
    "updated_at": "2024-11-20T10:35:00.000000"
  }
}
```

### 7. Cancel Order
```bash
ORDER_ID="550e8400-e29b-41d4-a716-446655440000"
curl -X POST http://localhost:5000/orders/$ORDER_ID/cancel
```

---

## Inventory Service Examples

### 1. Health Check
```bash
curl -X GET http://localhost:5001/health
```

### 2. Get All Inventory
```bash
curl -X GET http://localhost:5001/inventory
```

**Expected Response:**
```json
{
  "inventory": [
    {
      "product_id": "product-001",
      "name": "Laptop Computer",
      "available_quantity": 100,
      "reserved_quantity": 0,
      "total_quantity": 100
    },
    {
      "product_id": "product-002",
      "name": "Wireless Mouse",
      "available_quantity": 500,
      "reserved_quantity": 0,
      "total_quantity": 500
    },
    {
      "product_id": "product-003",
      "name": "Mechanical Keyboard",
      "available_quantity": 200,
      "reserved_quantity": 0,
      "total_quantity": 200
    }
  ],
  "count": 3
}
```

### 3. Get Specific Product Inventory
```bash
curl -X GET http://localhost:5001/inventory/product-001
```

**Expected Response:**
```json
{
  "inventory": {
    "product_id": "product-001",
    "name": "Laptop Computer",
    "available_quantity": 100,
    "reserved_quantity": 0,
    "total_quantity": 100
  }
}
```

### 4. Reserve Inventory (Phase 1)
```bash
curl -X POST http://localhost:5001/inventory/reserve \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 5,
    "order_id": "test-order-123"
  }'
```

**Expected Response:**
```json
{
  "message": "Inventory reserved successfully",
  "reservation_id": "770e8400-e29b-41d4-a716-446655440000",
  "expires_at": "2024-11-20T10:45:00.000000"
}
```

### 5. Confirm Reservation (Phase 2)
```bash
RESERVATION_ID="770e8400-e29b-41d4-a716-446655440000"
curl -X POST http://localhost:5001/inventory/confirm \
  -H "Content-Type: application/json" \
  -d "{\"reservation_id\": \"$RESERVATION_ID\"}"
```

### 6. Release Inventory
```bash
curl -X POST http://localhost:5001/inventory/release \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 5
  }'
```

### 7. View Active Reservations
```bash
curl -X GET http://localhost:5001/reservations
```

---

## Complete Workflows

### Workflow 1: Successful Order Flow

```bash
# Step 1: Check inventory
echo "=== Step 1: Check Initial Inventory ==="
curl -s http://localhost:5001/inventory/product-001 | jq

# Step 2: Create order
echo -e "\n=== Step 2: Create Order ==="
ORDER_RESPONSE=$(curl -s -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 2,
    "customer_id": "test-customer"
  }')
echo $ORDER_RESPONSE | jq

# Step 3: Extract order ID
ORDER_ID=$(echo $ORDER_RESPONSE | jq -r '.order.order_id')
echo "Order ID: $ORDER_ID"

# Step 4: Check updated inventory
echo -e "\n=== Step 3: Check Updated Inventory ==="
curl -s http://localhost:5001/inventory/product-001 | jq

# Step 5: Complete the order
echo -e "\n=== Step 4: Complete Order ==="
curl -s -X POST http://localhost:5000/orders/$ORDER_ID/complete | jq

# Step 6: Verify final order state
echo -e "\n=== Step 5: Verify Order Status ==="
curl -s http://localhost:5000/orders/$ORDER_ID | jq
```

### Workflow 2: Order Cancellation Flow

```bash
# Step 1: Create order
echo "=== Creating Order ==="
ORDER_RESPONSE=$(curl -s -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-002",
    "quantity": 3,
    "customer_id": "cancel-customer"
  }')
ORDER_ID=$(echo $ORDER_RESPONSE | jq -r '.order.order_id')
echo "Order ID: $ORDER_ID"

# Step 2: Check inventory before cancellation
echo -e "\n=== Inventory Before Cancellation ==="
curl -s http://localhost:5001/inventory/product-002 | jq

# Step 3: Cancel order
echo -e "\n=== Cancelling Order ==="
curl -s -X POST http://localhost:5000/orders/$ORDER_ID/cancel | jq

# Step 4: Check inventory after cancellation
echo -e "\n=== Inventory After Cancellation ==="
curl -s http://localhost:5001/inventory/product-002 | jq
```

### Workflow 3: Multiple Orders for Same Product

```bash
# Create 3 orders for the same product
for i in {1..3}; do
  echo "=== Creating Order $i ==="
  curl -s -X POST http://localhost:5000/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"product_id\": \"product-003\",
      \"quantity\": 1,
      \"customer_id\": \"customer-$i\"
    }" | jq
  sleep 1
done

# Check inventory
echo -e "\n=== Final Inventory ==="
curl -s http://localhost:5001/inventory/product-003 | jq

# List all orders
echo -e "\n=== All Orders ==="
curl -s http://localhost:5000/orders | jq
```

---

## Error Scenarios

### 1. Insufficient Inventory
```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 10000,
    "customer_id": "customer-999"
  }'
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Inventory reservation failed: Insufficient inventory"
}
```

### 2. Invalid Quantity (Negative)
```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": -5,
    "customer_id": "customer-999"
  }'
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Quantity must be a positive integer"
}
```

### 3. Product Not Found
```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "non-existent-product",
    "quantity": 1,
    "customer_id": "customer-999"
  }'
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Inventory reservation failed: Product not found"
}
```

### 4. Missing Required Fields
```bash
curl -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001"
  }'
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Missing required fields: product_id, quantity, customer_id"
}
```

### 5. Order Not Found
```bash
curl -X GET http://localhost:5000/orders/invalid-order-id
```

**Expected Response (404 Not Found):**
```json
{
  "error": "Order not found"
}
```

### 6. Cannot Cancel Completed Order
```bash
# First create and complete an order
ORDER_RESPONSE=$(curl -s -X POST http://localhost:5000/orders \
  -H "Content-Type: application/json" \
  -d '{"product_id": "product-001", "quantity": 1, "customer_id": "test"}')
ORDER_ID=$(echo $ORDER_RESPONSE | jq -r '.order.order_id')

curl -s -X POST http://localhost:5000/orders/$ORDER_ID/complete

# Try to cancel
curl -X POST http://localhost:5000/orders/$ORDER_ID/cancel
```

**Expected Response (400 Bad Request):**
```json
{
  "error": "Cannot cancel order with status 'completed'"
}
```

---

## Advanced Testing

### Load Testing with Multiple Concurrent Orders

```bash
# Create 10 concurrent orders
for i in {1..10}; do
  (curl -s -X POST http://localhost:5000/orders \
    -H "Content-Type: application/json" \
    -d "{
      \"product_id\": \"product-002\",
      \"quantity\": 1,
      \"customer_id\": \"concurrent-$i\"
    }" > /dev/null) &
done

# Wait for all background jobs to complete
wait

echo "All orders submitted!"

# Check inventory
curl -s http://localhost:5001/inventory/product-002 | jq

# Count orders
curl -s http://localhost:5000/orders | jq '.count'
```

### Testing Reservation Expiration

```bash
# Reserve inventory without confirming
echo "=== Creating Reservation ==="
RESERVE_RESPONSE=$(curl -s -X POST http://localhost:5001/inventory/reserve \
  -H "Content-Type: application/json" \
  -d '{
    "product_id": "product-001",
    "quantity": 10,
    "order_id": "test-expiration"
  }')
echo $RESERVE_RESPONSE | jq

RESERVATION_ID=$(echo $RESERVE_RESPONSE | jq -r '.reservation_id')

# Check inventory (should show reserved)
echo -e "\n=== Inventory With Reservation ==="
curl -s http://localhost:5001/inventory/product-001 | jq

# Wait for expiration (15 minutes in production, can be tested by modifying the code)
echo -e "\nReservation will expire after 15 minutes..."
echo "Reservation ID: $RESERVATION_ID"

# Note: To test expiration immediately, modify RESERVATION_TIMEOUT_MINUTES
# in inventory-service/app.py to a smaller value like 1 minute
```

---

## Using jq for Pretty Printing

If you have `jq` installed, you can pipe responses through it for better formatting:

```bash
curl -s http://localhost:5000/orders | jq '.'
curl -s http://localhost:5001/inventory | jq '.inventory[] | {product_id, name, available_quantity}'
```

## Using Postman

Import this collection into Postman:

```json
{
  "info": {
    "name": "Microservices Lab",
    "schema": "https://schema.getpostman.com/json/collection/v2.1.0/collection.json"
  },
  "item": [
    {
      "name": "Order Service",
      "item": [
        {
          "name": "Health Check",
          "request": {
            "method": "GET",
            "url": "http://localhost:5000/health"
          }
        },
        {
          "name": "Create Order",
          "request": {
            "method": "POST",
            "url": "http://localhost:5000/orders",
            "header": [{"key": "Content-Type", "value": "application/json"}],
            "body": {
              "mode": "raw",
              "raw": "{\n  \"product_id\": \"product-001\",\n  \"quantity\": 2,\n  \"customer_id\": \"customer-123\"\n}"
            }
          }
        }
      ]
    }
  ]
}
```
