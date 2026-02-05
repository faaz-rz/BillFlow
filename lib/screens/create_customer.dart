import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/customer.dart';
import '../services/db_service.dart';

class CreateCustomerScreen extends StatefulWidget {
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
            TextFormField(controller: _name, decoration: InputDecoration(labelText: 'Name'), validator: (v)=> v==null||v.trim().isEmpty ? 'Enter name' : null),
            TextFormField(controller: _phone, decoration: InputDecoration(labelText: 'Phone'), validator: (v)=> v==null||v.trim().isEmpty ? 'Enter phone' : null, keyboardType: TextInputType.phone),
            TextFormField(controller: _address, decoration: InputDecoration(labelText: 'Address (optional)')),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                final c = Customer(name: _name.text.trim(), phone: _phone.text.trim(), address: _address.text.trim());
                final key = await db.addCustomer(c);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Customer added (#$key)')));
                Navigator.pop(context);
              },
              child: Text('Save'),
            )
          ]),
        ),
      ),
    );
  }
}
