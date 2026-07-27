import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../services/db_service.dart';

class CreateCustomerScreen extends StatefulWidget {
  const CreateCustomerScreen({super.key});

  @override
  State<CreateCustomerScreen> createState() => _CreateCustomerScreenState();
}

class _CreateCustomerScreenState extends State<CreateCustomerScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: Text('Create Customer')),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Form(
          key: _form,
          child: Column(children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Enter name' : null,
            ),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Phone'),
              validator: (value) {
                final phone = value?.trim() ?? '';
                if (phone.isEmpty) return 'Enter phone';
                if (phone.replaceAll(RegExp(r'\D'), '').length < 7) {
                  return 'Enter a valid phone number';
                }
                return null;
              },
              keyboardType: TextInputType.phone,
            ),
            TextFormField(
              controller: _address,
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  const InputDecoration(labelText: 'Address (optional)'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;

                final phone = _phone.text.trim();
                if (db.customerPhoneExists(phone)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('A customer with this phone already exists'),
                    ),
                  );
                  return;
                }

                final c = Customer(
                  name: _name.text.trim(),
                  phone: phone,
                  address: _address.text.trim(),
                );
                final key = await db.addCustomer(c);
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);
                messenger.showSnackBar(
                  SnackBar(content: Text('Customer added (#$key)')),
                );
              },
              child: const Text('Save'),
            )
          ]),
        ),
      ),
    );
  }
}
