import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/expense.dart';
import '../services/db_service.dart';

class EditExpenseScreen extends StatefulWidget {
  final int expenseKey;
  final Expense expense;

  const EditExpenseScreen({
    super.key,
    required this.expenseKey,
    required this.expense,
  });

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
  void dispose() {
    chrController.dispose();
    particularsController.dispose();
    detailsController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text("Edit Expense"),
        actions: [
          IconButton(
            icon: Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text("Delete expense?"),
                  content: const Text(
                    "This expense will be permanently removed.",
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text("Cancel"),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text("Delete"),
                    ),
                  ],
                ),
              );
              if (confirmed != true) return;
              await db.deleteExpense(widget.expenseKey);
              if (!context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(context);
              messenger.showSnackBar(
                const SnackBar(content: Text("Expense Deleted")),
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
                  child: const Text("Pick Date"),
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
              onPressed: () async {
                final parsedAmount =
                    double.tryParse(amountController.text.trim());
                if (chrController.text.trim().isEmpty ||
                    particularsController.text.trim().isEmpty ||
                    parsedAmount == null ||
                    parsedAmount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Enter CHR, particulars, and a valid amount",
                      ),
                    ),
                  );
                  return;
                }

                final updated = Expense(
                  chrNo: chrController.text.trim(),
                  date: selectedDate,
                  particulars: particularsController.text.trim(),
                  details: detailsController.text.trim(),
                  amount: parsedAmount,
                );

                await db.updateExpense(widget.expenseKey, updated);
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.pop(context);

                messenger.showSnackBar(
                  const SnackBar(content: Text("Expense Updated")),
                );
              },
              child: const Text("Update"),
            ),
          ],
        ),
      ),
    );
  }
}
