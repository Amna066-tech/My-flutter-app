import 'package:flutter/material.dart';

class PharmacyScreen extends StatefulWidget {
  const PharmacyScreen({super.key});

  @override
  State<PharmacyScreen> createState() => _PharmacyScreenState();
}

class _PharmacyScreenState extends State<PharmacyScreen> {
  static const Color primaryNavy = Color(0xFF0F3866);

  final TextEditingController _medicineController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(text: '1');
  final TextEditingController _addressController = TextEditingController();

  bool _isChecking = false;
  bool _isAvailable = false;
  final int _unitPrice = 50;
  final int _deliveryFee = 100;

  @override
  void dispose() {
    _medicineController.dispose();
    _quantityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _checkAvailability() {
    FocusScope.of(context).unfocus();
    if (_medicineController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a medicine name")),
      );
      return;
    }

    setState(() {
      _isChecking = true;
    });

    // Simulate API call to check stock
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        setState(() {
          _isChecking = false;
          _isAvailable = true;
        });
      }
    });
  }

  void _confirmOrder() {
    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your delivery address")),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Order Requested", style: TextStyle(color: primaryNavy, fontWeight: FontWeight.bold)),
        content: const Text(
          "Your delivery request has been placed successfully. A delivery rider will contact you shortly.",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isAvailable = false;
                _medicineController.clear();
                _addressController.clear();
                _quantityController.text = '1';
              });
            },
            child: const Text("OK", style: TextStyle(color: primaryNavy, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    if (quantity < 1) quantity = 1;
    int medicineCost = quantity * _unitPrice;
    int totalPayable = medicineCost + _deliveryFee;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: primaryNavy,
        elevation: 0,
        title: const Text(
          "Pharmacy Delivery Service",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Medicine Search Input
            TextField(
              controller: _medicineController,
              decoration: InputDecoration(
                hintText: "Search Medicine for Delivery",
                prefixIcon: const Icon(Icons.search, color: primaryNavy),
                fillColor: Colors.white,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: primaryNavy, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Quantity Field
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              onChanged: (val) => setState(() {}),
              decoration: InputDecoration(
                labelText: "Quantity",
                labelStyle: const TextStyle(color: primaryNavy),
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Icon(Icons.shopping_basket_outlined, color: primaryNavy),
                ),
                fillColor: Colors.white,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: primaryNavy),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: primaryNavy),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: primaryNavy, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Check Delivery Availability Button
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryNavy,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  elevation: 2,
                ),
                onPressed: _isChecking ? null : _checkAvailability,
                child: _isChecking
                    ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                )
                    : const Text(
                  "Check Delivery Availability",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Stock Details & Order Section
            if (_isAvailable) ...[
              const SizedBox(height: 16),

              // In Stock Card Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA5D6A7)),
                ),
                child: const Text(
                  "In Stock & Available for Home Delivery!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF2E7D32),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Delivery Details Header
              const Text(
                "Delivery Details",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryNavy,
                ),
              ),
              const SizedBox(height: 12),

              // Address Field
              TextField(
                controller: _addressController,
                decoration: InputDecoration(
                  hintText: "Full Home / Hospital Address",
                  hintStyle: TextStyle(color: Colors.grey.shade600),
                  prefixIcon: const Icon(Icons.location_on, color: primaryNavy),
                  fillColor: Colors.white,
                  filled: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: primaryNavy, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Billing Breakdown Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(10),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Medicine Cost (x$quantity):",
                          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                        ),
                        Text(
                          "Rs. $medicineCost",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primaryNavy,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20, color: Colors.black12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Home Delivery Fee:",
                          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                        ),
                        Text(
                          "Rs. $_deliveryFee",
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primaryNavy,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20, color: Colors.black12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Total Payable (COD):",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryNavy,
                          ),
                        ),
                        Text(
                          "Rs. $totalPayable",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: const [
                        Icon(Icons.local_shipping_outlined, size: 18, color: Colors.grey),
                        SizedBox(width: 8),
                        Text(
                          "Est. Delivery Time: 30-45 Mins",
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Confirm Button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    elevation: 2,
                  ),
                  onPressed: _confirmOrder,
                  icon: const Icon(Icons.two_wheeler, color: Colors.white),
                  label: const Text(
                    "Confirm & Request Delivery",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}