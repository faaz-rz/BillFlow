import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../models/expense.dart';
import '../services/db_service.dart';
import '../services/pdf_service.dart';
import 'edit_expense.dart';

class ExpensesTab extends StatefulWidget {
  const ExpensesTab({super.key});

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  final chrController = TextEditingController();
  final particulars = TextEditingController();
  final details = TextEditingController();
  final amount = TextEditingController();

  DateTime selectedDate = DateTime.now();

  String selectedMonth =
      "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}";

  String selectedYear = DateTime.now().year.toString();

  String? selectedChr;

  List<String> chrList(DbService db) {
    final list =
        db.allExpenses().map((e) => e.value.chrNo.trim()).toSet().toList();
    list.removeWhere((e) => e.isEmpty);
    list.sort();
    return list;
  }

  void resetForm() {
    chrController.clear();
    particulars.clear();
    details.clear();
    amount.clear();
    selectedDate = DateTime.now();
  }

  @override
  void dispose() {
    chrController.dispose();
    particulars.dispose();
    details.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);

    return ValueListenableBuilder(
      valueListenable: db.expensesListenable(),
      builder: (context, _, __) {
        final allEntries = selectedChr == null
            ? db.allExpenses()
            : db.expensesForChr(selectedChr!);

        final monthEntries = db
            .expensesForMonth(selectedMonth)
            .where((e) =>
                selectedChr == null || e.value.chrNo.trim() == selectedChr)
            .toList();

        final yearEntries = db
            .expensesForYear(selectedYear)
            .where((e) =>
                selectedChr == null || e.value.chrNo.trim() == selectedChr)
            .toList();

        final totalAll = db.totalExpense(allEntries);
        final totalMonth = db.totalExpense(monthEntries);
        final totalYear = db.totalExpense(yearEntries);

        final months = {
          selectedMonth,
          ...db.allExpenses().map((e) =>
              "${e.value.date.year}-${e.value.date.month.toString().padLeft(2, '0')}"),
        }.toList()
          ..sort((a, b) => b.compareTo(a));

        final years = {
          selectedYear,
          ...db.allExpenses().map((e) => e.value.date.year.toString()),
        }.toList()
          ..sort((a, b) => b.compareTo(a));
        final chrOptions = {
          ...chrList(db),
          if (selectedChr != null) selectedChr!,
        }.toList()
          ..sort();

        return Scaffold(
          appBar: AppBar(
            title: Text("Expenses"),
            actions: [
              PopupMenuButton<String>(
                icon: Icon(Icons.picture_as_pdf),
                onSelected: (choice) async {
                  if (choice == "Monthly") {
                    await PdfService().generateMonthlyExpenseReport(
                      month: selectedMonth,
                      expenses: monthEntries,
                      totalExpense: totalMonth,
                    );
                  } else {
                    await PdfService().generateYearlyExpenseReport(
                      year: selectedYear,
                      expenses: yearEntries,
                      totalExpense: totalYear,
                    );
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                      value: "Monthly", child: Text("Monthly Report")),
                  PopupMenuItem(value: "Yearly", child: Text("Yearly Report")),
                ],
              )
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // -------------------
                // FILTER — CHR
                // -------------------
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        hint: Text("Filter by CHR"),
                        value: selectedChr,
                        items: chrOptions.map((c) {
                          return DropdownMenuItem(
                            value: c,
                            child: Text(c),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => selectedChr = value);
                        },
                      ),
                    ),
                    if (selectedChr != null)
                      IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () => setState(() => selectedChr = null),
                      )
                  ],
                ),

                SizedBox(height: 10),

                // -------------------
                // MONTH / YEAR PICKERS
                // -------------------
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedMonth,
                        items: months.map((m) {
                          final formatted = DateFormat("MMMM yyyy")
                              .format(DateFormat("yyyy-MM").parse(m));
                          return DropdownMenuItem(
                            value: m,
                            child: Text(formatted),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => selectedMonth = v!),
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selectedYear,
                        items: years.map((y) {
                          return DropdownMenuItem(value: y, child: Text(y));
                        }).toList(),
                        onChanged: (v) => setState(() => selectedYear = v!),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 10),

                // -------------------
                // ANALYTICS DISPLAY
                // -------------------
                Row(
                  children: [
                    _box("Total", "₹${totalAll.toStringAsFixed(2)}",
                        Colors.blue),
                    SizedBox(width: 6),
                    _box("Month", "₹${totalMonth.toStringAsFixed(2)}",
                        Colors.orange),
                    SizedBox(width: 6),
                    _box("Year", "₹${totalYear.toStringAsFixed(2)}",
                        Colors.purple),
                  ],
                ),

                SizedBox(height: 16),

                // -------------------
                // FORM INPUTS
                // -------------------
                TextField(
                    controller: chrController,
                    decoration: const InputDecoration(labelText: "CHR No")),
                TextField(
                    controller: particulars,
                    textCapitalization: TextCapitalization.sentences,
                    decoration:
                        const InputDecoration(labelText: "Particulars")),
                TextField(
                    controller: details,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: "Details")),
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: "Expense Amount"),
                ),

                SizedBox(height: 10),

                // -------------------
                // DATE PICKER
                // -------------------
                Row(
                  children: [
                    Text(
                        "Date: ${DateFormat('dd/MM/yyyy').format(selectedDate)}"),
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
                    )
                  ],
                ),

                SizedBox(height: 10),

                ElevatedButton(
                  onPressed: () async {
                    final expenseAmount = double.tryParse(amount.text.trim());
                    if (chrController.text.trim().isEmpty ||
                        particulars.text.trim().isEmpty ||
                        expenseAmount == null ||
                        expenseAmount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              "Enter CHR, particulars, and a valid amount"),
                        ),
                      );
                      return;
                    }

                    await db.addExpense(
                      Expense(
                        chrNo: chrController.text.trim(),
                        date: selectedDate,
                        particulars: particulars.text.trim(),
                        details: details.text.trim(),
                        amount: expenseAmount,
                      ),
                    );

                    resetForm();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Expense Added!")));
                  },
                  child: const Text("Add Expense"),
                ),

                SizedBox(height: 15),

                // -------------------
                // EXPENSE LIST
                // -------------------
                Builder(
                  builder: (context) {
                    final list = allEntries;

                    if (list.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: Text("No expenses added yet")),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final key = list[i].key;
                        final e = list[i].value;

                        return Card(
                          child: ListTile(
                            title: Text(
                                "${e.particulars} — ₹${e.amount.toStringAsFixed(2)}"),
                            subtitle: Text(
                                "CHR: ${e.chrNo} • ${DateFormat('dd/MM/yyyy').format(e.date)}"),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // EDIT
                                IconButton(
                                  icon: Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditExpenseScreen(
                                          expenseKey: key as int,
                                          expense: e,
                                        ),
                                      ),
                                    );
                                  },
                                ),

                                // DELETE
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
                                            onPressed: () => Navigator.pop(
                                                dialogContext, false),
                                            child: const Text("Cancel"),
                                          ),
                                          FilledButton(
                                            onPressed: () => Navigator.pop(
                                                dialogContext, true),
                                            child: const Text("Delete"),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true) return;
                                    await db.deleteExpense(key);
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Deleted")),
                                    );
                                  },
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _box(String label, String value, Color c) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: c.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: c)),
            SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
