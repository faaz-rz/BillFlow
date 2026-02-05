import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../services/db_service.dart';

class EditCustomerScreen extends StatefulWidget {
  final int customerKey;
  final Customer customer;

  const EditCustomerScreen({
    super.key,
    required this.customerKey,
    required this.customer,
  });

  @override
  State<EditCustomerScreen> createState() => _EditCustomerScreenState();
}

class _EditCustomerScreenState extends State<EditCustomerScreen> {
  late TextEditingController nameCtrl;
  late TextEditingController phoneCtrl;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.customer.name);
    phoneCtrl = TextEditingController(text: widget.customer.phone);
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: const Text("Edit Customer")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: "Customer Name"),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: "Phone Number"),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                child: const Text("Save Changes"),
                onPressed: () async {
                  final updated = Customer(
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    address: phoneCtrl.text.trim(),
                  );

                  await db.updateCustomer(widget.customerKey, updated);

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Customer Updated")),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
