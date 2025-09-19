import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/dress_service.dart';
import "checkout.dart";

class CartPage extends StatefulWidget {
  @override
  _CartPageState createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late String currentUserID;
  List<Map<String, dynamic>> cartItems = [];
  bool isLoading = true;
  DressService dressService = DressService();  // Create instance of DressService

  @override
  void initState() {
    super.initState();
    currentUserID = FirebaseAuth.instance.currentUser!.uid;
    _loadCartData();
  }

  Future<void> _loadCartData() async {
    try {
      // Fetch cart items from Firestore
      final userDoc = await _firestore.collection('users').doc(currentUserID).get();
      final List<dynamic> cartData = userDoc.data()?['Cart'] ?? [];

      // Log cart data for debugging
      print("Cart Data: $cartData");

      // Extract dress IDs from the cartData
      Set<int> cartDressIds = {};
      for (var item in cartData) {
        if (item is Map<String, dynamic> && item.containsKey('dressID')) {
          int dressID = int.tryParse(item['dressID'].toString()) ?? 0;
          if (dressID != 0) {
            cartDressIds.add(dressID);  // Collect unique dressIDs
          }
        }
      }

      // Log the extracted dress IDs for debugging
      print("Cart Dress IDs: $cartDressIds");

      if (cartDressIds.isEmpty) {
        // If there are no valid dress IDs in the cart
        setState(() {
          isLoading = false;
          cartItems = [];  // Ensure cartItems is empty
        });
        return;
      }

      // Fetch dress details from DressService for only the dress IDs in the cart
      Map<String, Map<String, dynamic>> dressDetails = await dressService.fetchDressDetailsFromSheet1(cartDressIds.toList());

      // Log fetched dress details for debugging
      print("Fetched Dress Details: $dressDetails");

      // Build cart items with complete dress details for only the dress IDs in the cart
      List<Map<String, dynamic>> tempCartItems = [];
      for (var item in cartData) {
        if (item is Map<String, dynamic> && item.containsKey('dressID')) {
          int dressID = int.tryParse(item['dressID'].toString()) ?? 0;
          int quantity = item['quantity'];

          // Check if the dress ID exists in the fetched details
          var dressInfo = dressDetails[dressID.toString()] ?? {}; // Get dress details

          if (dressInfo.isNotEmpty) {
            // Add the dress details to the cart items if the dress exists in fetched details
            tempCartItems.add({
              'dressID': dressID,
              'name': dressInfo['name'],
              'price': double.parse(dressInfo['price'].toString()),
              'image': dressInfo['image'],
              'quantity': quantity,
            });
          }
        }
      }

      // Log final cart items for debugging
      print("Final Cart Items: $tempCartItems");

      setState(() {
        cartItems = tempCartItems;
        isLoading = false;
      });
    } catch (error) {
      print("Error loading cart: $error");
      setState(() {
        isLoading = false;
      });
    }
  }

  void _updateQuantity(int dressID, int newQuantity) async {
    final userDoc = _firestore.collection('users').doc(currentUserID);

    // Ensure dressID is treated as an int for comparison
    int itemIndex = cartItems.indexWhere((item) => item['dressID'] == dressID);
    
    if (itemIndex != -1) {
      // Check if the new quantity is valid (greater than 0)
      if (newQuantity > 0) {
        // Update the local cartItems list with the new quantity
        setState(() {
          cartItems[itemIndex]['quantity'] = newQuantity;  // Update quantity in the list
        });

        // Get the updated cart list (with only dressID and quantity)
        List<Map<String, dynamic>> updatedCart = cartItems.map((item) {
          return {
            'dressID': item['dressID'],  // This should be an int
            'quantity': item['quantity'],
          };
        }).toList();

        try {
          // Update the entire Cart array in Firestore with the simplified data
          await userDoc.update({
            'Cart': updatedCart, // Set the entire updated cart array with only essential fields
          });
          print("Cart updated in Firestore successfully!");
        } catch (error) {
          print("Error updating cart in Firestore: $error");
        }
      } else {
        print("Invalid quantity: $newQuantity");
      }
    } else {
      print("Item with dressID $dressID not found in cart");
    }
  }

  double _calculateTotal() {
    return cartItems.fold(0, (sum, item) => sum + (item['price'] * item['quantity']));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Cart'),
        backgroundColor: Colors.deepPurple,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : cartItems.isEmpty
              ? Center(child: Text('Your cart is empty!'))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        itemCount: cartItems.length,
                        itemBuilder: (context, index) {
                          var item = cartItems[index];
                          return Card(
                            margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: Image.network(item['image'], width: 50, height: 50, fit: BoxFit.cover),
                              title: Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Quantity: ${item['quantity']} | \$${item['price']}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.remove_circle, color: Colors.red),
                                    onPressed: () {
                                      if (item['quantity'] > 1) {
                                        _updateQuantity(item['dressID'], item['quantity'] - 1);
                                      }
                                    },
                                  ),
                                  Text('${item['quantity']}'),
                                  IconButton(
                                    icon: Icon(Icons.add_circle, color: Colors.green),
                                    onPressed: () {
                                      _updateQuantity(item['dressID'], item['quantity'] + 1);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total: \$${_calculateTotal().toStringAsFixed(2)}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          ElevatedButton(
							  onPressed: () {
								Navigator.push(
								  context,
								  MaterialPageRoute(
									builder: (context) => CheckoutPage(
									  totalAmount: _calculateTotal(), 
									  cartItems: cartItems,
									),
								  ),
								);
							  },
							  child: Text('Checkout'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
