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
  final _formKey = GlobalKey<FormState>();
  late TextEditingController nameCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController addressCtrl;

  @override
  void initState() {
    super.initState();
    nameCtrl = TextEditingController(text: widget.customer.name);
    phoneCtrl = TextEditingController(text: widget.customer.phone);
    addressCtrl = TextEditingController(text: widget.customer.address);
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: const Text("Edit Customer")),
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Customer Name"),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Enter name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: "Phone Number"),
                validator: (value) {
                  final phone = value?.trim() ?? '';
                  if (phone.isEmpty) return 'Enter phone';
                  if (phone.replaceAll(RegExp(r'\D'), '').length < 7) {
                    return 'Enter a valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: addressCtrl,
                decoration: const InputDecoration(labelText: "Address"),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  child: const Text("Save Changes"),
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;

                    final phone = phoneCtrl.text.trim();
                    if (db.customerPhoneExists(
                      phone,
                      excludingKey: widget.customerKey,
                    )) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('A customer with this phone already exists'),
                        ),
                      );
                      return;
                    }

                    final updated = Customer(
                      name: nameCtrl.text.trim(),
                      phone: phone,
                      address: addressCtrl.text.trim(),
                    );

                    await db.updateCustomer(widget.customerKey, updated);
                    if (!context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    messenger.showSnackBar(
                      const SnackBar(content: Text("Customer Updated")),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
