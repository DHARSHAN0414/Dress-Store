import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'cartPage.dart';

class DressDetailsPage extends StatefulWidget {
  final Map<String, dynamic> dress;

  DressDetailsPage({required this.dress});

  @override
  _DressDetailsPageState createState() => _DressDetailsPageState();
}

class _DressDetailsPageState extends State<DressDetailsPage> {
  bool _isAddedToCart = false;
  late String currentUserID;
  late Map<String, dynamic> dress;

  @override
  void initState() {
    super.initState();
    dress = widget.dress;
    currentUserID = FirebaseAuth.instance.currentUser!.uid;
    _checkIfAddedToCart();
  }

  // Check if the item is already added to the cart
  Future<void> _checkIfAddedToCart() async {
    final userDoc = FirebaseFirestore.instance.collection('users').doc(currentUserID);
    final userSnapshot = await userDoc.get();

    if (userSnapshot.exists) {
      final cart = userSnapshot.data()?['Cart'] as List<dynamic>? ?? [];
      setState(() {
        // Check if the dressID exists in the cart
        _isAddedToCart = cart.any((item) => item['dressID'] == dress['id']);
      });
    }
  }

  // Add or remove item from the cart in Firestore
  Future<void> _toggleCart() async {
    final userDoc = FirebaseFirestore.instance.collection('users').doc(currentUserID);
    final userSnapshot = await userDoc.get();
    List<dynamic> cart = userSnapshot.data()?['Cart'] ?? [];

    final existingIndex = cart.indexWhere((item) => item['dressID'] == dress['id']);

    if (existingIndex != -1) {
      // If item exists, remove it from the cart
      cart.removeAt(existingIndex);
      setState(() {
        _isAddedToCart = false;
      });
    } else {
      // If item is not in the cart, add it
      cart.add({
        'dressID': dress['id'],
        'quantity': 1,
      });
      setState(() {
        _isAddedToCart = true;
      });
    }

    // Update Firestore
    await userDoc.update({'Cart': cart});
  }

  // Buy Now button functionality (Navigate to checkout or another page)
  void _buyNow() {
    // Implement buy now functionality, such as navigating to a checkout page.
    print('Buying now...');
  }

  // Navigate to CartPage
  void _navigateToCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CartPage()), // Navigate to CartPage
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(dress['name']!),
        backgroundColor: Colors.deepPurple,
        actions: [
          IconButton(
            icon: Icon(Icons.shopping_cart),
            onPressed: _navigateToCart, // Navigate to CartPage on icon click
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              dress['image']!,
              height: 250,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
            SizedBox(height: 16),
            Text(
              dress['name']!,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              '\$${dress['price']}',
              style: TextStyle(fontSize: 20, color: Colors.black),
            ),
            SizedBox(height: 8),
            Text(
              dress['description']!,
              style: TextStyle(fontSize: 16),
            ),
            Spacer(),
            // Add to Cart and Buy Now Buttons
            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: _toggleCart,
                    child: Text(_isAddedToCart ? 'Remove from Cart' : 'Add to Cart'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isAddedToCart ? Colors.red : Colors.deepPurple,
                    ),
                  ),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _buyNow,
                    child: Text('Buy Now'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
