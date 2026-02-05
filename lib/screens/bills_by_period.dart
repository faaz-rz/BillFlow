import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/db_service.dart';
import '../models/bill.dart';
import '../services/pdf_service.dart';
import 'edit_bill.dart';

class BillsByPeriodScreen extends StatefulWidget {
  final String? year;
  final String? month;
  final int? customerKey;

  const BillsByPeriodScreen({
    super.key,
    this.year,
    this.month,
    this.customerKey,
  });

  @override
  State<BillsByPeriodScreen> createState() => _BillsByPeriodScreenState();
}

class _BillsByPeriodScreenState extends State<BillsByPeriodScreen> {
  late DbService db;

  @override
  Widget build(BuildContext context) {
    db = Provider.of<DbService>(context, listen: false);

    List<MapEntry<dynamic, Bill>> entries = db.allBillsList();

    // Filter customer
    if (widget.customerKey != null) {
      entries = entries
          .where((e) => e.value.customerId == widget.customerKey.toString())
          .toList();
    }

    // Filter year
    if (widget.year != null) {
      entries =
          entries.where((e) => e.value.month.startsWith(widget.year!)).toList();
    }

    // Filter month
    if (widget.month != null) {
      entries = entries.where((e) => e.value.month == widget.month).toList();
    }

    // Sort
    entries.sort((a, b) => b.value.createdAt.compareTo(a.value.createdAt));

    final analytics = db.computeAnalytics(entries);

    String title = "Bills";
    if (widget.customerKey != null) title = "Customer Bills";
    if (widget.year != null && widget.month == null)
      title = "Bills — ${widget.year}";
    if (widget.month != null) title = db.displayMonth(widget.month!);

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(title, style: const TextStyle(color: Colors.black87)),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            _background(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _analyticsRow(analytics),
                const SizedBox(height: 16),

                // 🔥 Always show PDF buttons on month screen
                if (widget.month != null) _pdfButtons(entries),

                const SizedBox(height: 12),

                Expanded(
                  child: entries.isEmpty
                      ? Center(
                          child: Text("No bills found",
                              style: TextStyle(
                                  color: Colors.grey[700], fontSize: 16)),
                        )
                      : _billList(entries),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 📌 PDF Button Row
  Widget _pdfButtons(List<MapEntry<dynamic, Bill>> entries) {
    final db = Provider.of<DbService>(context, listen: false);

    // Filtered bills
    final varisankhyaBills =
        entries.where((e) => e.value.incomeType == "Varisankhya").toList();

    final donationBills =
        entries.where((e) => e.value.incomeType == "Donation").toList();

    // Separate analytics for each group
    final analyticsVar = db.computeAnalytics(varisankhyaBills);
    final analyticsDon = db.computeAnalytics(donationBills);
    final analyticsCombined = db.computeDualIncomeAnalytics(entries);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 10,
        children: [
          _pdfBtn("Varisankhya Report", Colors.teal, () async {
            await PdfService().generateIncomeTypeMonthlyReport(
              month: widget.month!,
              type: "Varisankhya",
              bills: varisankhyaBills
                  .map((e) => MapEntry(e.key as int, e.value))
                  .toList(),
              analytics: analyticsVar,
            );
          }),
          _pdfBtn("Donation Report", Colors.orange, () async {
            await PdfService().generateIncomeTypeMonthlyReport(
              month: widget.month!,
              type: "Donation",
              bills: donationBills
                  .map((e) => MapEntry(e.key as int, e.value))
                  .toList(),
              analytics: analyticsDon,
            );
          }),
          _pdfBtn("Combined Income", Colors.blue, () async {
            await PdfService().generateCombinedIncomeReport(
              month: widget.month!,
              bills:
                  entries.map((e) => MapEntry(e.key as int, e.value)).toList(),
              analytics: analyticsCombined,
            );
          }),
        ],
      ),
    );
  }

  Widget _pdfBtn(String text, Color color, Function action) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
      style: ElevatedButton.styleFrom(backgroundColor: color),
      label: Text(text, style: const TextStyle(color: Colors.white)),
      onPressed: () async {
        await action();
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("$text downloaded!")));
      },
    );
  }

  /// Background gradient
  Widget _background() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEAFBF7), Color(0xFFF7FFFA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }

  /// Analytics boxes
  Widget _analyticsRow(Map<String, dynamic> a) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _glassBox("Total Bills", "${a['total']}"),
          _glassBox("Paid (${a['paidCount']})",
              "₹${a['paidAmount'].toStringAsFixed(2)}",
              icon: Icons.check_circle, color: Colors.green),
          _glassBox("Unpaid (${a['unpaidCount']})",
              "₹${a['unpaidAmount'].toStringAsFixed(2)}",
              icon: Icons.error_outline, color: Colors.red),
          _glassBox("Collection", "${a['collectionRate'].toStringAsFixed(1)}%",
              icon: Icons.analytics, color: Colors.blue),
        ],
      ),
    );
  }

  Widget _glassBox(String title, String value, {IconData? icon, Color? color}) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: Colors.white.withOpacity(0.18),
        border: Border.all(color: Colors.white.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          if (icon != null) Icon(icon, color: color ?? Colors.teal, size: 22),
          if (icon != null) const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(color: Colors.grey[800], fontSize: 13)),
                const SizedBox(height: 6),
                Text(value,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Bill List
  Widget _billList(List<MapEntry<dynamic, Bill>> entries) {
    return ValueListenableBuilder(
      valueListenable: db.billsListenable(),
      builder: (_, __, ___) {
        final newEntries =
            widget.month != null ? db.billsForMonth(widget.month!) : entries;

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: newEntries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            final key = newEntries[i].key as int;
            final bill = newEntries[i].value;
            return _BillTile(billKey: key, bill: bill);
          },
        );
      },
    );
  }
}

/// 🔹 Bill Tile UI (unchanged except receipt/edit logic stays)
class _BillTile extends StatelessWidget {
  final int billKey;
  final Bill bill;

  const _BillTile({required this.billKey, required this.bill});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);
    final bool paid = bill.status == 'paid';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: paid
            ? Colors.green.withOpacity(0.08)
            : Colors.red.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: paid ? Colors.green.shade300 : Colors.red.shade300,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.customerName,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(bill.phone),
                const SizedBox(height: 6),
                Text(
                  "Billed: ${DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(bill.month))}",
                  style: TextStyle(color: Colors.grey[700]),
                ),
                if (paid && bill.paidAt != null)
                  Text(
                    "Paid at: ${DateFormat.yMd().add_jm().format(bill.paidAt!)}",
                    style: const TextStyle(fontSize: 12),
                  ),
                Text(
                  "Income: ${bill.incomeType}",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade800,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Amount: ₹${bill.amount.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // 👉 Right-side controls
          Column(
            children: [
              // Toggle Paid/Unpaid
              GestureDetector(
                onTap: () async => await db.togglePaid(billKey),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: paid ? Colors.green : Colors.red,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(paid ? Icons.check : Icons.close,
                          size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(
                        paid ? "PAID" : "UNPAID",
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // ✏️ EDIT BUTTON
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditBillScreen(
                        billKey: billKey,
                        bill: bill,
                      ),
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.edit, size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Text(
                        "Edit",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),
              // 🗑 DELETE BUTTON WITH CONFIRMATION
              IconButton(
                icon: Icon(Icons.delete, color: Colors.red),
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text("Delete Bill?"),
                      content: Text(
                          "Are you sure you want to delete this bill? This action cannot be undone."),
                      actions: [
                        TextButton(
                          child: Text("Cancel"),
                          onPressed: () => Navigator.of(ctx).pop(false),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                          child: Text("Delete"),
                          onPressed: () => Navigator.of(ctx).pop(true),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    await db.deleteBill(billKey);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text("Bill Deleted"),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              ),

              // 📄 Receipt button
              if (paid)
                GestureDetector(
                  onTap: () async {
                    await PdfService().generateReceipt(
                      billKey: billKey,
                      bill: bill,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Receipt downloaded!")),
                    );
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.picture_as_pdf,
                            size: 16, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          "Receipt",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
