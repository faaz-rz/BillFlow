import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/bill.dart';
import '../services/db_service.dart';

class EditBillScreen extends StatefulWidget {
  final int billKey;
  final Bill bill;

  const EditBillScreen({
    super.key,
    required this.billKey,
    required this.bill,
  });

  @override
  State<EditBillScreen> createState() => _EditBillScreenState();
}

class _EditBillScreenState extends State<EditBillScreen> {
  final TextEditingController amountController = TextEditingController();

  String selectedMonth = "";
  String selectedIncomeType = "";

  @override
  void initState() {
    super.initState();
    amountController.text = widget.bill.amount.toString();
    selectedMonth = widget.bill.month;
    selectedIncomeType = widget.bill.incomeType;
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Bill"),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Amount field
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Amount",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Income Type Dropdown
            Row(
              children: [
                const Text("Income Type:", style: TextStyle(fontSize: 16)),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: selectedIncomeType,
                  items: IncomeType.values
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) => setState(() => selectedIncomeType = val!),
                )
              ],
            ),

            const SizedBox(height: 16),

            // Month picker
            Row(
              children: [
                const Text("Month:", style: TextStyle(fontSize: 16)),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateFormat("yyyy-MM").parse(selectedMonth),
                      firstDate: DateTime(DateTime.now().year - 5),
                      lastDate: DateTime(DateTime.now().year + 5),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedMonth = DateFormat("yyyy-MM")
                            .format(DateTime(picked.year, picked.month));
                      });
                    }
                  },
                  child: Text(DateFormat("MMMM yyyy")
                      .format(DateFormat("yyyy-MM").parse(selectedMonth))),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final newAmount = double.tryParse(amountController.text) ?? 0;
                  if (newAmount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Enter a valid amount")),
                    );
                    return;
                  }

                  final updatedBill = widget.bill.copyWith(
                    amount: newAmount,
                    month: selectedMonth,
                    incomeType: selectedIncomeType,
                  );
                  await db.updateBill(widget.billKey, updatedBill);
                  if (!context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  messenger.showSnackBar(
                    const SnackBar(content: Text("Bill Updated!")),
                  );
                },
                child: const Text("Save Changes",
                    style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
