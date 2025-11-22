from flask import Flask, request, jsonify
import requests
import os
import uuid
from datetime import datetime
from typing import Dict, List

app = Flask(__name__)

# Configuration
INVENTORY_SERVICE_URL = os.environ.get(
    'INVENTORY_SERVICE_URL', 
    'http://localhost:5001'
)
REQUEST_TIMEOUT = 5  # seconds

# In-memory storage for orders
orders: Dict[str, dict] = {}


class OrderError(Exception):
    """Custom exception for order-related errors"""
    pass


@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint for Kubernetes probes"""
    return jsonify({
        'status': 'healthy',
        'service': 'order-service',
        'timestamp': datetime.utcnow().isoformat()
    }), 200


@app.route('/orders', methods=['POST'])
def create_order():
    """
    Create a new order with inventory reservation
    
    Request body:
    {
        "product_id": "string",
        "quantity": int,
        "customer_id": "string"
    }
    """
    try:
        data = request.get_json()
        
        # Validate request
        if not data or not all(k in data for k in ['product_id', 'quantity', 'customer_id']):
            return jsonify({
                'error': 'Missing required fields: product_id, quantity, customer_id'
            }), 400
        
        product_id = data['product_id']
        quantity = data['quantity']
        customer_id = data['customer_id']
        
        # Validate quantity
        if not isinstance(quantity, int) or quantity <= 0:
            return jsonify({'error': 'Quantity must be a positive integer'}), 400
        
        # Generate order ID
        order_id = str(uuid.uuid4())
        
        # Phase 1: Reserve inventory
        try:
            reserve_response = requests.post(
                f'{INVENTORY_SERVICE_URL}/inventory/reserve',
                json={
                    'product_id': product_id,
                    'quantity': quantity,
                    'order_id': order_id
                },
                timeout=REQUEST_TIMEOUT
            )
            
            if reserve_response.status_code != 200:
                error_msg = reserve_response.json().get('error', 'Unknown error')
                return jsonify({
                    'error': f'Inventory reservation failed: {error_msg}'
                }), 400
            
            reservation_data = reserve_response.json()
            reservation_id = reservation_data.get('reservation_id')
            
        except requests.exceptions.Timeout:
            return jsonify({
                'error': 'Inventory service timeout during reservation'
            }), 504
        except requests.exceptions.RequestException as e:
            return jsonify({
                'error': f'Inventory service unavailable: {str(e)}'
            }), 503
        
        # Create order in pending state
        order = {
            'order_id': order_id,
            'customer_id': customer_id,
            'product_id': product_id,
            'quantity': quantity,
            'status': 'pending',
            'reservation_id': reservation_id,
            'created_at': datetime.utcnow().isoformat(),
            'updated_at': datetime.utcnow().isoformat()
        }
        orders[order_id] = order
        
        # Phase 2: Confirm inventory reservation
        try:
            confirm_response = requests.post(
                f'{INVENTORY_SERVICE_URL}/inventory/confirm',
                json={'reservation_id': reservation_id},
                timeout=REQUEST_TIMEOUT
            )
            
            if confirm_response.status_code == 200:
                # Update order status to confirmed
                orders[order_id]['status'] = 'confirmed'
                orders[order_id]['updated_at'] = datetime.utcnow().isoformat()
            else:
                # Confirmation failed, mark order as failed
                orders[order_id]['status'] = 'failed'
                orders[order_id]['updated_at'] = datetime.utcnow().isoformat()
                return jsonify({
                    'error': 'Order confirmation failed',
                    'order': orders[order_id]
                }), 500
                
        except requests.exceptions.RequestException as e:
            # Confirmation failed due to network error
            # Reservation will auto-expire in inventory service
            orders[order_id]['status'] = 'failed'
            orders[order_id]['updated_at'] = datetime.utcnow().isoformat()
            return jsonify({
                'error': f'Order confirmation failed: {str(e)}',
                'order': orders[order_id]
            }), 500
        
        return jsonify({
            'message': 'Order created successfully',
            'order': orders[order_id]
        }), 201
        
    except Exception as e:
        return jsonify({
            'error': f'Internal server error: {str(e)}'
        }), 500


@app.route('/orders', methods=['GET'])
def get_orders():
    """Get all orders, optionally filtered by customer_id"""
    customer_id = request.args.get('customer_id')
    
    if customer_id:
        filtered_orders = [
            order for order in orders.values() 
            if order['customer_id'] == customer_id
        ]
        return jsonify({
            'orders': filtered_orders,
            'count': len(filtered_orders)
        }), 200
    
    return jsonify({
        'orders': list(orders.values()),
        'count': len(orders)
    }), 200


@app.route('/orders/<order_id>', methods=['GET'])
def get_order(order_id: str):
    """Get a specific order by ID"""
    if order_id not in orders:
        return jsonify({'error': 'Order not found'}), 404
    
    return jsonify({'order': orders[order_id]}), 200


@app.route('/orders/<order_id>/cancel', methods=['POST'])
def cancel_order(order_id: str):
    """
    Cancel an order and release inventory
    """
    if order_id not in orders:
        return jsonify({'error': 'Order not found'}), 404
    
    order = orders[order_id]
    
    # Check if order can be cancelled
    if order['status'] not in ['pending', 'confirmed']:
        return jsonify({
            'error': f"Cannot cancel order with status '{order['status']}'"
        }), 400
    
    # Release inventory if order was confirmed
    if order['status'] == 'confirmed':
        try:
            release_response = requests.post(
                f'{INVENTORY_SERVICE_URL}/inventory/release',
                json={
                    'product_id': order['product_id'],
                    'quantity': order['quantity']
                },
                timeout=REQUEST_TIMEOUT
            )
            
            if release_response.status_code != 200:
                return jsonify({
                    'error': 'Failed to release inventory'
                }), 500
                
        except requests.exceptions.RequestException as e:
            return jsonify({
                'error': f'Inventory service unavailable: {str(e)}'
            }), 503
    
    # Update order status
    orders[order_id]['status'] = 'cancelled'
    orders[order_id]['updated_at'] = datetime.utcnow().isoformat()
    
    return jsonify({
        'message': 'Order cancelled successfully',
        'order': orders[order_id]
    }), 200


@app.route('/orders/<order_id>/complete', methods=['POST'])
def complete_order(order_id: str):
    """Mark an order as completed"""
    if order_id not in orders:
        return jsonify({'error': 'Order not found'}), 404
    
    order = orders[order_id]
    
    if order['status'] != 'confirmed':
        return jsonify({
            'error': f"Cannot complete order with status '{order['status']}'"
        }), 400
    
    orders[order_id]['status'] = 'completed'
    orders[order_id]['updated_at'] = datetime.utcnow().isoformat()
    
    return jsonify({
        'message': 'Order completed successfully',
        'order': orders[order_id]
    }), 200


@app.route('/', methods=['GET'])
def index():
    """Service information endpoint"""
    return jsonify({
        'service': 'Order Service',
        'version': '1.0.0',
        'endpoints': {
            'POST /orders': 'Create a new order',
            'GET /orders': 'Get all orders',
            'GET /orders/<id>': 'Get specific order',
            'POST /orders/<id>/cancel': 'Cancel an order',
            'POST /orders/<id>/complete': 'Complete an order',
            'GET /health': 'Health check'
        }
    }), 200


if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=False)
