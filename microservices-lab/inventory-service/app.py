from flask import Flask, request, jsonify
import os
import uuid
from datetime import datetime, timedelta
from typing import Dict
from threading import Lock

app = Flask(__name__)

# Thread-safe lock for inventory operations
inventory_lock = Lock()

# In-memory storage
inventory: Dict[str, dict] = {
    'product-001': {
        'product_id': 'product-001',
        'name': 'Laptop Computer',
        'available_quantity': 100,
        'reserved_quantity': 0,
        'total_quantity': 100
    },
    'product-002': {
        'product_id': 'product-002',
        'name': 'Wireless Mouse',
        'available_quantity': 500,
        'reserved_quantity': 0,
        'total_quantity': 500
    },
    'product-003': {
        'product_id': 'product-003',
        'name': 'Mechanical Keyboard',
        'available_quantity': 200,
        'reserved_quantity': 0,
        'total_quantity': 200
    }
}

# Reservations storage: {reservation_id: reservation_data}
reservations: Dict[str, dict] = {}

# Configuration
RESERVATION_TIMEOUT_MINUTES = 15


def cleanup_expired_reservations():
    """Remove expired reservations and restore inventory"""
    current_time = datetime.utcnow()
    expired_reservations = []
    
    with inventory_lock:
        for reservation_id, reservation in reservations.items():
            expiry_time = datetime.fromisoformat(reservation['expires_at'])
            if current_time > expiry_time:
                expired_reservations.append(reservation_id)
        
        # Release expired reservations
        for reservation_id in expired_reservations:
            reservation = reservations[reservation_id]
            product_id = reservation['product_id']
            quantity = reservation['quantity']
            
            if product_id in inventory:
                inventory[product_id]['reserved_quantity'] -= quantity
                inventory[product_id]['available_quantity'] += quantity
            
            del reservations[reservation_id]
    
    return len(expired_reservations)


@app.route('/health', methods=['GET'])
def health():
    """Health check endpoint for Kubernetes probes"""
    # Cleanup expired reservations during health check
    cleanup_expired_reservations()
    
    return jsonify({
        'status': 'healthy',
        'service': 'inventory-service',
        'timestamp': datetime.utcnow().isoformat()
    }), 200


@app.route('/inventory', methods=['GET'])
def get_all_inventory():
    """Get all inventory information"""
    return jsonify({
        'inventory': list(inventory.values()),
        'count': len(inventory)
    }), 200


@app.route('/inventory/<product_id>', methods=['GET'])
def get_inventory(product_id: str):
    """Get inventory information for a specific product"""
    if product_id not in inventory:
        return jsonify({'error': 'Product not found'}), 404
    
    return jsonify({'inventory': inventory[product_id]}), 200


@app.route('/inventory/reserve', methods=['POST'])
def reserve_inventory():
    """
    Reserve inventory for an order (Phase 1 of two-phase commit)
    
    Request body:
    {
        "product_id": "string",
        "quantity": int,
        "order_id": "string"
    }
    """
    try:
        data = request.get_json()
        
        # Validate request
        if not data or not all(k in data for k in ['product_id', 'quantity', 'order_id']):
            return jsonify({
                'error': 'Missing required fields: product_id, quantity, order_id'
            }), 400
        
        product_id = data['product_id']
        quantity = data['quantity']
        order_id = data['order_id']
        
        # Validate quantity
        if not isinstance(quantity, int) or quantity <= 0:
            return jsonify({'error': 'Quantity must be a positive integer'}), 400
        
        with inventory_lock:
            # Check if product exists
            if product_id not in inventory:
                return jsonify({'error': 'Product not found'}), 404
            
            # Check if sufficient inventory available
            if inventory[product_id]['available_quantity'] < quantity:
                return jsonify({
                    'error': 'Insufficient inventory',
                    'available': inventory[product_id]['available_quantity'],
                    'requested': quantity
                }), 400
            
            # Create reservation
            reservation_id = str(uuid.uuid4())
            expires_at = datetime.utcnow() + timedelta(minutes=RESERVATION_TIMEOUT_MINUTES)
            
            reservation = {
                'reservation_id': reservation_id,
                'product_id': product_id,
                'quantity': quantity,
                'order_id': order_id,
                'status': 'reserved',
                'created_at': datetime.utcnow().isoformat(),
                'expires_at': expires_at.isoformat()
            }
            
            # Update inventory
            inventory[product_id]['available_quantity'] -= quantity
            inventory[product_id]['reserved_quantity'] += quantity
            
            # Store reservation
            reservations[reservation_id] = reservation
        
        return jsonify({
            'message': 'Inventory reserved successfully',
            'reservation_id': reservation_id,
            'expires_at': expires_at.isoformat()
        }), 200
        
    except Exception as e:
        return jsonify({
            'error': f'Internal server error: {str(e)}'
        }), 500


@app.route('/inventory/confirm', methods=['POST'])
def confirm_reservation():
    """
    Confirm a reservation (Phase 2 of two-phase commit)
    Converts temporary reservation into permanent inventory deduction
    
    Request body:
    {
        "reservation_id": "string"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'reservation_id' not in data:
            return jsonify({'error': 'Missing reservation_id'}), 400
        
        reservation_id = data['reservation_id']
        
        with inventory_lock:
            # Check if reservation exists
            if reservation_id not in reservations:
                return jsonify({'error': 'Reservation not found'}), 404
            
            reservation = reservations[reservation_id]
            
            # Check if reservation has expired
            expiry_time = datetime.fromisoformat(reservation['expires_at'])
            if datetime.utcnow() > expiry_time:
                # Clean up expired reservation
                product_id = reservation['product_id']
                quantity = reservation['quantity']
                inventory[product_id]['reserved_quantity'] -= quantity
                inventory[product_id]['available_quantity'] += quantity
                del reservations[reservation_id]
                
                return jsonify({'error': 'Reservation has expired'}), 400
            
            # Confirm reservation (just update status, inventory already adjusted)
            reservation['status'] = 'confirmed'
            reservation['confirmed_at'] = datetime.utcnow().isoformat()
            
            # Update total quantity (permanent deduction)
            product_id = reservation['product_id']
            quantity = reservation['quantity']
            inventory[product_id]['reserved_quantity'] -= quantity
            inventory[product_id]['total_quantity'] -= quantity
        
        return jsonify({
            'message': 'Reservation confirmed successfully',
            'reservation': reservation
        }), 200
        
    except Exception as e:
        return jsonify({
            'error': f'Internal server error: {str(e)}'
        }), 500


@app.route('/inventory/release', methods=['POST'])
def release_inventory():
    """
    Release inventory back (for order cancellation)
    
    Request body:
    {
        "product_id": "string",
        "quantity": int
    }
    """
    try:
        data = request.get_json()
        
        if not data or not all(k in data for k in ['product_id', 'quantity']):
            return jsonify({
                'error': 'Missing required fields: product_id, quantity'
            }), 400
        
        product_id = data['product_id']
        quantity = data['quantity']
        
        # Validate quantity
        if not isinstance(quantity, int) or quantity <= 0:
            return jsonify({'error': 'Quantity must be a positive integer'}), 400
        
        with inventory_lock:
            # Check if product exists
            if product_id not in inventory:
                return jsonify({'error': 'Product not found'}), 404
            
            # Release inventory
            inventory[product_id]['available_quantity'] += quantity
            inventory[product_id]['total_quantity'] += quantity
        
        return jsonify({
            'message': 'Inventory released successfully',
            'inventory': inventory[product_id]
        }), 200
        
    except Exception as e:
        return jsonify({
            'error': f'Internal server error: {str(e)}'
        }), 500


@app.route('/inventory/cancel', methods=['POST'])
def cancel_reservation():
    """
    Cancel a specific reservation and restore inventory
    
    Request body:
    {
        "reservation_id": "string"
    }
    """
    try:
        data = request.get_json()
        
        if not data or 'reservation_id' not in data:
            return jsonify({'error': 'Missing reservation_id'}), 400
        
        reservation_id = data['reservation_id']
        
        with inventory_lock:
            # Check if reservation exists
            if reservation_id not in reservations:
                return jsonify({'error': 'Reservation not found'}), 404
            
            reservation = reservations[reservation_id]
            product_id = reservation['product_id']
            quantity = reservation['quantity']
            
            # Restore inventory
            inventory[product_id]['reserved_quantity'] -= quantity
            inventory[product_id]['available_quantity'] += quantity
            
            # Remove reservation
            del reservations[reservation_id]
        
        return jsonify({
            'message': 'Reservation cancelled successfully'
        }), 200
        
    except Exception as e:
        return jsonify({
            'error': f'Internal server error: {str(e)}'
        }), 500


@app.route('/reservations', methods=['GET'])
def get_reservations():
    """Get all active reservations (for debugging)"""
    cleanup_expired_reservations()
    return jsonify({
        'reservations': list(reservations.values()),
        'count': len(reservations)
    }), 200


@app.route('/', methods=['GET'])
def index():
    """Service information endpoint"""
    return jsonify({
        'service': 'Inventory Service',
        'version': '1.0.0',
        'endpoints': {
            'GET /inventory': 'Get all inventory',
            'GET /inventory/<id>': 'Get specific product inventory',
            'POST /inventory/reserve': 'Reserve inventory',
            'POST /inventory/confirm': 'Confirm reservation',
            'POST /inventory/release': 'Release inventory',
            'POST /inventory/cancel': 'Cancel reservation',
            'GET /reservations': 'Get all reservations',
            'GET /health': 'Health check'
        }
    }), 200


if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5001))
    app.run(host='0.0.0.0', port=port, debug=False)
