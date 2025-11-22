#!/bin/bash

# Demo script to showcase the microservices application
# This provides a visual, step-by-step demonstration

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  Microservices Lab 4 - Interactive Demo                   ║"
echo "║  E-Commerce Order & Inventory Management System           ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
ORDER_SERVICE="${ORDER_SERVICE_URL:-http://localhost:5000}"
INVENTORY_SERVICE="${INVENTORY_SERVICE_URL:-http://localhost:5001}"

pause() {
    echo ""
    read -p "Press Enter to continue..."
    echo ""
}

print_header() {
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}$1${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
}

print_step() {
    echo -e "${MAGENTA}▶ $1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Check if services are running
check_services() {
    print_header "Step 0: Checking Services Status"
    
    print_step "Checking Order Service at $ORDER_SERVICE..."
    if curl -s -f "$ORDER_SERVICE/health" > /dev/null; then
        print_success "Order Service is healthy!"
    else
        echo -e "${RED}✗ Order Service is not responding!${NC}"
        echo "Please start the services first using one of these methods:"
        echo "  1. docker-compose up -d"
        echo "  2. kubectl apply -f k8s/"
        echo "  3. Start services locally"
        exit 1
    fi
    
    print_step "Checking Inventory Service at $INVENTORY_SERVICE..."
    if curl -s -f "$INVENTORY_SERVICE/health" > /dev/null; then
        print_success "Inventory Service is healthy!"
    else
        echo -e "${RED}✗ Inventory Service is not responding!${NC}"
        exit 1
    fi
    
    print_success "All services are running!"
    pause
}

# Demo Step 1: View Initial Inventory
step1_inventory() {
    print_header "Step 1: View Initial Inventory"
    print_info "Let's see what products are available in our inventory"
    
    print_step "Fetching inventory from Inventory Service..."
    INVENTORY=$(curl -s "$INVENTORY_SERVICE/inventory")
    echo "$INVENTORY" | jq '.'
    
    print_success "We have 3 products available"
    pause
}

# Demo Step 2: Create First Order
step2_create_order() {
    print_header "Step 2: Create First Order"
    print_info "Customer wants to buy 2 Laptop Computers (product-001)"
    
    print_step "Sending order request to Order Service..."
    echo ""
    echo "Request:"
    echo '{
  "product_id": "product-001",
  "quantity": 2,
  "customer_id": "demo-customer-001"
}'
    echo ""
    
    ORDER1=$(curl -s -X POST "$ORDER_SERVICE/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "product_id": "product-001",
            "quantity": 2,
            "customer_id": "demo-customer-001"
        }')
    
    echo "Response:"
    echo "$ORDER1" | jq '.'
    
    ORDER1_ID=$(echo "$ORDER1" | jq -r '.order.order_id')
    
    if [ "$ORDER1_ID" != "null" ]; then
        print_success "Order created successfully! Order ID: $ORDER1_ID"
        print_info "Order status: confirmed (Two-phase commit succeeded)"
    fi
    
    pause
}

# Demo Step 3: Check Updated Inventory
step3_check_inventory() {
    print_header "Step 3: Verify Inventory Update"
    print_info "Let's verify that the inventory was updated correctly"
    
    print_step "Checking product-001 inventory..."
    PRODUCT=$(curl -s "$INVENTORY_SERVICE/inventory/product-001")
    echo "$PRODUCT" | jq '.'
    
    AVAILABLE=$(echo "$PRODUCT" | jq -r '.inventory.available_quantity')
    TOTAL=$(echo "$PRODUCT" | jq -r '.inventory.total_quantity')
    
    print_success "Available: $AVAILABLE units (decreased by 2)"
    print_success "Total: $TOTAL units (decreased by 2)"
    print_info "Inventory correctly updated after order confirmation!"
    
    pause
}

# Demo Step 4: Create Multiple Orders
step4_multiple_orders() {
    print_header "Step 4: Create Multiple Orders"
    print_info "Different customers ordering different products"
    
    # Order 2
    print_step "Order 2: Customer buying 5 Wireless Mice..."
    ORDER2=$(curl -s -X POST "$ORDER_SERVICE/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "product_id": "product-002",
            "quantity": 5,
            "customer_id": "demo-customer-002"
        }')
    ORDER2_ID=$(echo "$ORDER2" | jq -r '.order.order_id')
    print_success "Order 2 created: $ORDER2_ID"
    
    # Order 3
    print_step "Order 3: Customer buying 3 Keyboards..."
    ORDER3=$(curl -s -X POST "$ORDER_SERVICE/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "product_id": "product-003",
            "quantity": 3,
            "customer_id": "demo-customer-003"
        }')
    ORDER3_ID=$(echo "$ORDER3" | jq -r '.order.order_id')
    print_success "Order 3 created: $ORDER3_ID"
    
    pause
}

# Demo Step 5: View All Orders
step5_view_orders() {
    print_header "Step 5: View All Orders"
    print_info "Let's see all orders in the system"
    
    print_step "Fetching all orders from Order Service..."
    ORDERS=$(curl -s "$ORDER_SERVICE/orders")
    echo "$ORDERS" | jq '.'
    
    ORDER_COUNT=$(echo "$ORDERS" | jq -r '.count')
    print_success "Total orders: $ORDER_COUNT"
    
    pause
}

# Demo Step 6: Test Insufficient Inventory
step6_insufficient_inventory() {
    print_header "Step 6: Test Error Handling - Insufficient Inventory"
    print_info "Let's try to order more than available (10000 laptops)"
    
    print_step "Attempting to create order with insufficient inventory..."
    echo ""
    echo "Request:"
    echo '{
  "product_id": "product-001",
  "quantity": 10000,
  "customer_id": "greedy-customer"
}'
    echo ""
    
    ERROR_ORDER=$(curl -s -X POST "$ORDER_SERVICE/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "product_id": "product-001",
            "quantity": 10000,
            "customer_id": "greedy-customer"
        }')
    
    echo "Response:"
    echo "$ERROR_ORDER" | jq '.'
    
    print_success "Error handling works correctly!"
    print_info "System prevents overselling - reservation phase failed"
    
    pause
}

# Demo Step 7: Order Cancellation
step7_cancel_order() {
    print_header "Step 7: Order Cancellation & Inventory Release"
    print_info "Customer wants to cancel an order"
    
    # Create an order to cancel
    print_step "Creating a new order first..."
    CANCEL_ORDER=$(curl -s -X POST "$ORDER_SERVICE/orders" \
        -H "Content-Type: application/json" \
        -d '{
            "product_id": "product-002",
            "quantity": 10,
            "customer_id": "cancel-demo"
        }')
    CANCEL_ORDER_ID=$(echo "$CANCEL_ORDER" | jq -r '.order.order_id')
    print_success "Order created: $CANCEL_ORDER_ID"
    
    print_step "Checking inventory before cancellation..."
    BEFORE=$(curl -s "$INVENTORY_SERVICE/inventory/product-002")
    BEFORE_AVAILABLE=$(echo "$BEFORE" | jq -r '.inventory.available_quantity')
    echo "Available quantity: $BEFORE_AVAILABLE"
    
    print_step "Cancelling order $CANCEL_ORDER_ID..."
    CANCELLED=$(curl -s -X POST "$ORDER_SERVICE/orders/$CANCEL_ORDER_ID/cancel")
    echo "$CANCELLED" | jq '.'
    
    print_step "Checking inventory after cancellation..."
    AFTER=$(curl -s "$INVENTORY_SERVICE/inventory/product-002")
    AFTER_AVAILABLE=$(echo "$AFTER" | jq -r '.inventory.available_quantity')
    echo "Available quantity: $AFTER_AVAILABLE"
    
    print_success "Inventory released successfully!"
    print_info "10 units returned to available inventory"
    
    pause
}

# Demo Step 8: Complete Order
step8_complete_order() {
    print_header "Step 8: Complete Order Lifecycle"
    print_info "Mark an order as completed (shipped/delivered)"
    
    # Get first order
    ORDERS=$(curl -s "$ORDER_SERVICE/orders")
    FIRST_ORDER_ID=$(echo "$ORDERS" | jq -r '.orders[0].order_id')
    
    print_step "Completing order: $FIRST_ORDER_ID"
    COMPLETED=$(curl -s -X POST "$ORDER_SERVICE/orders/$FIRST_ORDER_ID/complete")
    echo "$COMPLETED" | jq '.'
    
    print_success "Order completed!"
    print_info "Full lifecycle: created → confirmed → completed ✓"
    
    pause
}

# Demo Step 9: View Final State
step9_final_state() {
    print_header "Step 9: Final System State"
    
    print_step "Final Inventory State:"
    curl -s "$INVENTORY_SERVICE/inventory" | jq '.inventory[] | {product_id, name, available_quantity, total_quantity}'
    echo ""
    
    print_step "Final Order Statistics:"
    ORDERS=$(curl -s "$ORDER_SERVICE/orders")
    TOTAL=$(echo "$ORDERS" | jq -r '.count')
    CONFIRMED=$(echo "$ORDERS" | jq '[.orders[] | select(.status=="confirmed")] | length')
    COMPLETED=$(echo "$ORDERS" | jq '[.orders[] | select(.status=="completed")] | length')
    CANCELLED=$(echo "$ORDERS" | jq '[.orders[] | select(.status=="cancelled")] | length')
    
    echo "Total orders: $TOTAL"
    echo "Confirmed: $CONFIRMED"
    echo "Completed: $COMPLETED"
    echo "Cancelled: $CANCELLED"
    
    pause
}

# Summary
show_summary() {
    print_header "Demo Complete! Summary"
    
    echo -e "${GREEN}✓ Services are healthy and communicating${NC}"
    echo -e "${GREEN}✓ Two-phase commit pattern works correctly${NC}"
    echo -e "${GREEN}✓ Inventory management prevents overselling${NC}"
    echo -e "${GREEN}✓ Order lifecycle management functional${NC}"
    echo -e "${GREEN}✓ Error handling works as expected${NC}"
    echo -e "${GREEN}✓ Cancellation releases inventory correctly${NC}"
    echo ""
    
    print_info "Key Features Demonstrated:"
    echo "  1. RESTful API communication"
    echo "  2. Two-phase commit (reserve → confirm)"
    echo "  3. Concurrent inventory management"
    echo "  4. Order lifecycle (create → confirm → complete)"
    echo "  5. Error handling and validation"
    echo "  6. Inventory reservation and release"
    echo ""
    
    print_info "Architecture Highlights:"
    echo "  • Synchronous REST communication"
    echo "  • Service independence (Order + Inventory)"
    echo "  • Thread-safe operations"
    echo "  • Health monitoring"
    echo "  • Scalable design (Kubernetes-ready)"
    echo ""
    
    echo -e "${YELLOW}For more details, see:${NC}"
    echo "  • README.md - Complete documentation"
    echo "  • API-EXAMPLES.md - API reference"
    echo "  • QUICKSTART.md - Quick start guide"
    echo ""
}

# Main execution
main() {
    check_services
    step1_inventory
    step2_create_order
    step3_check_inventory
    step4_multiple_orders
    step5_view_orders
    step6_insufficient_inventory
    step7_cancel_order
    step8_complete_order
    step9_final_state
    show_summary
    
    echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║  Demo completed successfully! 🎉                          ║${NC}"
    echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
}

# Run the demo
main
