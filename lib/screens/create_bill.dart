import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/db_service.dart';
import '../models/bill.dart';

class CreateBillScreen extends StatefulWidget {
  const CreateBillScreen({super.key});

  @override
  State<CreateBillScreen> createState() => _CreateBillScreenState();
}

class _CreateBillScreenState extends State<CreateBillScreen> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController searchController = TextEditingController();

  // Selected month from calendar
  String selectedMonth = DateFormat('yyyy-MM').format(DateTime.now());

  // Selected customer details
  String? selectedCustomerId;
  String? selectedCustomerName;
  String? selectedPhone;

  // ⭐ ADDED — income type selection
  String incomeType = IncomeType.varisankhya;

  @override
  void dispose() {
    amountController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context);
    final customers = db.allCustomersList();

    // FILTERED LIST
    final filteredCustomers = customers.where((entry) {
      final c = entry.value;
      final query = searchController.text.toLowerCase();
      return c.name.toLowerCase().contains(query) ||
          c.phone.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Bill"),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              // ──────────────────────────────
              // SEARCH FIELD
              // ──────────────────────────────
              TextField(
                controller: searchController,
                decoration: InputDecoration(
                  labelText: "Search Customer",
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    if (value.trim() != selectedCustomerName) {
                      selectedCustomerId = null;
                      selectedCustomerName = null;
                      selectedPhone = null;
                    }
                  });
                },
              ),

              const SizedBox(height: 12),

              // ──────────────────────────────
              // SEARCH RESULT LIST
              // ──────────────────────────────
              SizedBox(
                height: 160,
                child: filteredCustomers.isEmpty
                    ? const Center(child: Text("No customer found"))
                    : ListView.builder(
                        itemCount: filteredCustomers.length,
                        itemBuilder: (_, index) {
                          final entry = filteredCustomers[index];
                          final key = entry.key as int;
                          final c = entry.value;

                          final isSelected =
                              selectedCustomerId == key.toString();

                          return ListTile(
                            title: Text(c.name),
                            subtitle: Text(c.phone),
                            trailing: isSelected
                                ? const Icon(Icons.check_circle,
                                    color: Colors.teal)
                                : null,
                            onTap: () {
                              setState(() {
                                selectedCustomerId = key.toString();
                                selectedCustomerName = c.name;
                                selectedPhone = c.phone;
                                searchController.text = c.name; // autofill
                              });
                            },
                          );
                        },
                      ),
              ),

              const SizedBox(height: 16),

              // ──────────────────────────────
              // AMOUNT FIELD
              // ──────────────────────────────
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

              // ⭐ ADDED — INCOME TYPE SECTION
              Row(
                children: [
                  const Text(
                    "Income Type:",
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: incomeType,
                    items: IncomeType.values.map((t) {
                      return DropdownMenuItem(
                        value: t,
                        child: Text(t),
                      );
                    }).toList(),
                    onChanged: (v) => setState(() => incomeType = v!),
                  )
                ],
              ),

              const SizedBox(height: 16),

              // ──────────────────────────────
              // MONTH PICKER BUTTON
              // ──────────────────────────────
              Row(
                children: [
                  const Text(
                    "Month:",
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month, color: Colors.white),
                    label: Text(
                      db.displayMonth(selectedMonth),
                      style: const TextStyle(color: Colors.white),
                    ),
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: now,
                        firstDate: DateTime(now.year - 10),
                        lastDate: DateTime(now.year + 10),
                      );

                      if (picked != null) {
                        setState(() {
                          selectedMonth = DateFormat('yyyy-MM')
                              .format(DateTime(picked.year, picked.month, 1));
                        });
                      }
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ──────────────────────────────
              // CREATE BILL BUTTON
              // ──────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () async {
                    if (selectedCustomerId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Please select a customer")),
                      );
                      return;
                    }

                    final amount = double.tryParse(amountController.text) ?? 0;
                    if (amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Enter a valid amount")),
                      );
                      return;
                    }

                    final bill = Bill(
                      customerId: selectedCustomerId!,
                      customerName: selectedCustomerName!,
                      phone: selectedPhone!,
                      month: selectedMonth,
                      incomeType: incomeType, // ⭐ ADDED
                      createdAt: DateTime.now(),
                      paidAt: null,
                      status: BillStatus.unpaid,
                      amount: amount,
                    );

                    final key = await db.addBill(bill);
                    if (!context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    messenger.showSnackBar(
                      SnackBar(content: Text("Bill created (#$key)")),
                    );
                  },
                  child: const Text(
                    "Create Bill",
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
