#!/bin/bash

# Test script for microservices application
# This script tests the Order and Inventory services

echo "============================================"
echo "Microservices Application Test Suite"
echo "============================================"
echo ""

# Configuration
ORDER_SERVICE_URL="${ORDER_SERVICE_URL:-http://localhost:5000}"
INVENTORY_SERVICE_URL="${INVENTORY_SERVICE_URL:-http://localhost:5001}"

echo "Order Service URL: $ORDER_SERVICE_URL"
echo "Inventory Service URL: $INVENTORY_SERVICE_URL"
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

test_endpoint() {
    local description=$1
    local method=$2
    local url=$3
    local data=$4
    local expected_status=$5
    
    echo -n "Testing: $description... "
    
    if [ -z "$data" ]; then
        response=$(curl -s -w "\n%{http_code}" -X $method "$url")
    else
        response=$(curl -s -w "\n%{http_code}" -X $method "$url" \
            -H "Content-Type: application/json" \
            -d "$data")
    fi
    
    status_code=$(echo "$response" | tail -n1)
    body=$(echo "$response" | head -n-1)
    
    if [ "$status_code" -eq "$expected_status" ]; then
        echo -e "${GREEN}PASS${NC} (Status: $status_code)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        echo "Response: $body" | head -c 200
        echo ""
    else
        echo -e "${RED}FAIL${NC} (Expected: $expected_status, Got: $status_code)"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        echo "Response: $body"
    fi
    echo ""
}

# Health Checks
echo -e "${YELLOW}=== Health Checks ===${NC}"
test_endpoint "Order Service Health" "GET" "$ORDER_SERVICE_URL/health" "" 200
test_endpoint "Inventory Service Health" "GET" "$INVENTORY_SERVICE_URL/health" "" 200
sleep 1

# Inventory Tests
echo -e "${YELLOW}=== Inventory Service Tests ===${NC}"
test_endpoint "Get All Inventory" "GET" "$INVENTORY_SERVICE_URL/inventory" "" 200
test_endpoint "Get Specific Product" "GET" "$INVENTORY_SERVICE_URL/inventory/product-001" "" 200
sleep 1

# Order Creation Tests
echo -e "${YELLOW}=== Order Creation Tests ===${NC}"
ORDER_DATA_1='{"product_id":"product-001","quantity":2,"customer_id":"customer-123"}'
test_endpoint "Create Order - Valid" "POST" "$ORDER_SERVICE_URL/orders" "$ORDER_DATA_1" 201
sleep 1

ORDER_DATA_2='{"product_id":"product-002","quantity":5,"customer_id":"customer-456"}'
test_endpoint "Create Order - Another Valid" "POST" "$ORDER_SERVICE_URL/orders" "$ORDER_DATA_2" 201
sleep 1

# Test insufficient inventory
ORDER_DATA_LARGE='{"product_id":"product-001","quantity":10000,"customer_id":"customer-789"}'
test_endpoint "Create Order - Insufficient Inventory" "POST" "$ORDER_SERVICE_URL/orders" "$ORDER_DATA_LARGE" 400
sleep 1

# Test invalid data
ORDER_DATA_INVALID='{"product_id":"product-001","quantity":-5,"customer_id":"customer-999"}'
test_endpoint "Create Order - Invalid Quantity" "POST" "$ORDER_SERVICE_URL/orders" "$ORDER_DATA_INVALID" 400
sleep 1

# Get Orders Tests
echo -e "${YELLOW}=== Get Orders Tests ===${NC}"
test_endpoint "Get All Orders" "GET" "$ORDER_SERVICE_URL/orders" "" 200
test_endpoint "Get Orders by Customer" "GET" "$ORDER_SERVICE_URL/orders?customer_id=customer-123" "" 200
sleep 1

# Create an order to get its ID for further tests
echo -e "${YELLOW}=== Setup for Order Operations ===${NC}"
ORDER_RESPONSE=$(curl -s -X POST "$ORDER_SERVICE_URL/orders" \
    -H "Content-Type: application/json" \
    -d '{"product_id":"product-003","quantity":1,"customer_id":"test-customer"}')
ORDER_ID=$(echo $ORDER_RESPONSE | grep -o '"order_id":"[^"]*' | cut -d'"' -f4)

if [ -n "$ORDER_ID" ]; then
    echo -e "${GREEN}Created test order with ID: $ORDER_ID${NC}"
    echo ""
    
    # Get specific order
    echo -e "${YELLOW}=== Order Retrieval Tests ===${NC}"
    test_endpoint "Get Specific Order" "GET" "$ORDER_SERVICE_URL/orders/$ORDER_ID" "" 200
    sleep 1
    
    # Complete order
    echo -e "${YELLOW}=== Order Status Tests ===${NC}"
    test_endpoint "Complete Order" "POST" "$ORDER_SERVICE_URL/orders/$ORDER_ID/complete" "" 200
    sleep 1
    
    # Try to cancel completed order (should fail)
    test_endpoint "Cancel Completed Order (Should Fail)" "POST" "$ORDER_SERVICE_URL/orders/$ORDER_ID/cancel" "" 400
else
    echo -e "${RED}Failed to create test order${NC}"
fi
sleep 1

# Create and cancel an order
echo -e "${YELLOW}=== Order Cancellation Tests ===${NC}"
CANCEL_ORDER_RESPONSE=$(curl -s -X POST "$ORDER_SERVICE_URL/orders" \
    -H "Content-Type: application/json" \
    -d '{"product_id":"product-002","quantity":3,"customer_id":"cancel-test"}')
CANCEL_ORDER_ID=$(echo $CANCEL_ORDER_RESPONSE | grep -o '"order_id":"[^"]*' | cut -d'"' -f4)

if [ -n "$CANCEL_ORDER_ID" ]; then
    echo -e "${GREEN}Created order to cancel with ID: $CANCEL_ORDER_ID${NC}"
    sleep 1
    test_endpoint "Cancel Order" "POST" "$ORDER_SERVICE_URL/orders/$CANCEL_ORDER_ID/cancel" "" 200
else
    echo -e "${RED}Failed to create order for cancellation test${NC}"
fi
sleep 1

# Reservation Tests
echo -e "${YELLOW}=== Reservation Tests ===${NC}"
test_endpoint "Get All Reservations" "GET" "$INVENTORY_SERVICE_URL/reservations" "" 200
sleep 1

# Summary
echo ""
echo "============================================"
echo -e "${YELLOW}Test Summary${NC}"
echo "============================================"
echo -e "Tests Passed: ${GREEN}$TESTS_PASSED${NC}"
echo -e "Tests Failed: ${RED}$TESTS_FAILED${NC}"
echo "Total Tests: $((TESTS_PASSED + TESTS_FAILED))"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed!${NC}"
    exit 1
fi
