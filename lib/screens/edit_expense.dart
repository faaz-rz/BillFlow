import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../services/db_service.dart';

class EditExpenseScreen extends StatefulWidget {
  final int expenseKey;
  final Expense expense;

  EditExpenseScreen({required this.expenseKey, required this.expense});

  @override
  State<EditExpenseScreen> createState() => _EditExpenseScreenState();
}

class _EditExpenseScreenState extends State<EditExpenseScreen> {
  late TextEditingController chrController;
  late TextEditingController particularsController;
  late TextEditingController detailsController;
  late TextEditingController amountController;

  late DateTime selectedDate;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.expense.date;
    chrController = TextEditingController(text: widget.expense.chrNo);
    particularsController =
        TextEditingController(text: widget.expense.particulars);
    detailsController = TextEditingController(text: widget.expense.details);
    amountController =
        TextEditingController(text: widget.expense.amount.toString());
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text("Edit Expense"),
        actions: [
          IconButton(
            icon: Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              await db.deleteExpense(widget.expenseKey);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Expense Deleted")),
              );
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: chrController,
              decoration: InputDecoration(labelText: "CHR No"),
            ),
            TextField(
              controller: particularsController,
              decoration: InputDecoration(labelText: "Particulars"),
            ),
            TextField(
              controller: detailsController,
              decoration: InputDecoration(labelText: "Details"),
            ),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Amount"),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Text("Date: ${DateFormat('dd/MM/yyyy').format(selectedDate)}"),
                Spacer(),
                TextButton(
                  child: Text("Pick Date"),
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) setState(() => selectedDate = d);
                  },
                ),
              ],
            ),
            SizedBox(height: 20),
            ElevatedButton(
              child: Text("Update"),
              onPressed: () async {
                final updated = Expense(
                  chrNo: chrController.text.trim(),
                  date: selectedDate,
                  particulars: particularsController.text.trim(),
                  details: detailsController.text.trim(),
                  amount: double.tryParse(amountController.text) ?? 0.0,
                );

                await db.updateExpense(widget.expenseKey, updated);
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Expense Updated")),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
