import 'package:flutter/material.dart';
import 'package:razorpay_web/razorpay_web.dart';

class CheckoutPage extends StatefulWidget {
  final double totalAmount;
  final List<Map<String, dynamic>> cartItems;

  CheckoutPage({required this.totalAmount, required this.cartItems});

  @override
  _CheckoutPageState createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();

    // Listen to Razorpay events (payment success, failure, etc.)
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
  }

  @override
  void dispose() {
    super.dispose();
    _razorpay.clear(); // Don't forget to clear the Razorpay instance
  }

  // Handle successful payment
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    // You can show a success dialog and update your Firestore or database
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Payment Successful'),
          content: Text('Payment ID: ${response.paymentId}'),
          actions: <Widget>[
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.pop(context);
                // Navigate to confirmation page or update cart status
              },
            ),
          ],
        );
      },
    );
  }

  // Handle failed payment (including cancellation)
  void _handlePaymentError(PaymentFailureResponse response) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Payment Failed or Canceled'),
          content: Text('Error: ${response.message}'),
          actions: <Widget>[
            TextButton(
              child: Text('OK'),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  // Initialize Razorpay and start the payment
  void _startPayment() {
    var options = {
      'key': 'rzp_test_1PQbkWIVhEvbNX', // Replace with your Razorpay key
      'amount': (widget.totalAmount * 100).toString(), // Convert to paise
      'name': 'Your Shop Name',
      'description': 'Payment for your order',
      'prefill': {
        'contact': '1234567890', // User's contact number (optional)
        'email': 'user@example.com', // User's email (optional)
      },
      'external': {
        'wallets': ['paypal', 'phonepe'] // Add wallets if necessary
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      print("Error opening Razorpay: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Checkout'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children: [
          // Cart Summary Section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Total Amount: \$${widget.totalAmount.toStringAsFixed(2)}',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: widget.cartItems.length,
              itemBuilder: (context, index) {
                var item = widget.cartItems[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: Image.network(item['image'], width: 50, height: 50, fit: BoxFit.cover),
                    title: Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Quantity: ${item['quantity']} | \$${item['price']}'),
                  ),
                );
              },
            ),
          ),
          // Checkout Button
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: _startPayment,
              child: Text('Pay Now'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            ),
          ),
        ],
      ),
    );
  }
}
