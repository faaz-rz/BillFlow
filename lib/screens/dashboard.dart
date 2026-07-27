import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/db_service.dart';
import 'customers_screen.dart';
import 'create_bill.dart';
import 'bills_by_period.dart';
import '../services/pdf_service.dart';
import 'edit_bill.dart'; // or the correct path you used
import '../models/bill.dart'; // Add this import if Bill is defined in models/bill.dart
import 'expense_tab.dart'; // adjust path if different

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? selectedYear;
  String? selectedMonth;
  late DbService db;

  @override
  void initState() {
    super.initState();
    selectedYear = null;
    selectedMonth = null;
  }

  @override
  Widget build(BuildContext context) {
    db = Provider.of<DbService>(context, listen: false);

    return Scaffold(
      backgroundColor: const Color(0xFFF6FBFA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: const Text(
          'Billing Manager',
          style: TextStyle(color: Colors.black87),
        ),
        actions: [
          IconButton(
            tooltip: 'Customers',
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => CustomersScreen())),
            icon: const Icon(Icons.person, color: Colors.teal),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFeafaf7), Color(0xFFf7fff9)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: Listenable.merge([
                db.customersListenable(),
                db.billsListenable(),
              ]),
              builder: (context, _) {
                final years = db
                    .allBillsList()
                    .map((entry) => entry.value.month.split('-').first)
                    .toSet()
                    .toList()
                  ..sort((a, b) => b.compareTo(a));

                return SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopSummaryRow(),
                      const SizedBox(height: 16),

                      // ACTION BUTTONS
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _outlineGlassButton(
                            Icons.person_add,
                            'Customers',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CustomersScreen()),
                            ),
                          ),
                          _outlineGlassButton(
                            Icons.add_box,
                            'Create Bill',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const CreateBillScreen()),
                            ),
                          ),
                          _outlineGlassButton(
                            Icons.analytics,
                            'Analytics',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const BillsByPeriodScreen()),
                            ),
                          ),
                          _outlineGlassButton(
                            Icons.money_off,
                            'Expenses',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ExpensesTab(),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      Text(
                        'Years',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),

                      SizedBox(
                        height: 180,
                        child: years.isEmpty
                            ? Center(
                                child: Text('No billing years yet',
                                    style: TextStyle(color: Colors.grey[700])),
                              )
                            : ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: years.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (_, i) {
                                  final y = years[i];
                                  final entries = db.billsForYear(y);
                                  final analytics =
                                      db.computeAnalytics(entries);
                                  final isSelected = selectedYear == y;

                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        selectedYear =
                                            selectedYear == y ? null : y;
                                        selectedMonth = null;
                                      });
                                    },
                                    child: _YearCard(
                                      year: y,
                                      total: analytics['total'],
                                      paidCount: analytics['paidCount'],
                                      paidAmount: analytics['paidAmount'],
                                      unpaidCount: analytics['unpaidCount'],
                                      unpaidAmount: analytics['unpaidAmount'],
                                      selected: isSelected,
                                    ),
                                  );
                                },
                              ),
                      ),

                      const SizedBox(height: 18),

                      selectedYear != null
                          ? _buildYearDetails(selectedYear!)
                          : Padding(
                              padding:
                                  const EdgeInsets.only(top: 8.0, bottom: 40),
                              child: Text(
                                'Tap a year to view month analytics & bills.',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // SUMMARY ROW
  Widget _buildTopSummaryRow() {
    final custCount = db.allCustomersList().length;
    final allBills = db.allBillsList();
    final unpaid = allBills.where((e) => !e.value.isPaid).length;

    return Row(
      children: [
        Expanded(
          child: _glassSummary(
            'Customers',
            '$custCount',
            icon: Icons.people,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _glassSummary(
            'Total Bills',
            '${allBills.length}',
            icon: Icons.receipt_long,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _glassSummary(
            'Unpaid',
            '$unpaid',
            color: Colors.red,
            icon: Icons.error,
          ),
        ),
      ],
    );
  }

  // YEAR DETAILS SECTION
  Widget _buildYearDetails(String year) {
    final entries = db.billsForYear(year);
    final analytics = db.computeAnalytics(entries);
    final yearlyIncome = db.computeYearlyIncomeAnalytics(entries);
    final months = db.monthsInYear(year);

    final varisankhyaIncome = yearlyIncome['varIncome'] as double;
    final donationIncome = yearlyIncome['donIncome'] as double;
    final totalIncome = yearlyIncome['totalYearIncome'] as double;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analytics – $year',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _glassAnalyticsCard('Total Bills', '${analytics['total']}'),

            _glassAnalyticsCard(
              'Paid (${analytics['paidCount']})',
              '₹${analytics['paidAmount'].toStringAsFixed(2)}',
              color: Colors.green.shade50,
            ),

            _glassAnalyticsCard(
              'Unpaid (${analytics['unpaidCount']})',
              '₹${analytics['unpaidAmount'].toStringAsFixed(2)}',
              color: Colors.red.shade50,
            ),

            _glassAnalyticsCard(
              'Collection',
              '${analytics['collectionRate'].toStringAsFixed(1)}%',
            ),

            // NEW ANALYTICS
            _glassAnalyticsCard(
              'Varisankhya Income',
              '₹${varisankhyaIncome.toStringAsFixed(2)}',
              color: Colors.blue.shade50,
            ),

            _glassAnalyticsCard(
              'Donation Income',
              '₹${donationIncome.toStringAsFixed(2)}',
              color: Colors.purple.shade50,
            ),

            _glassAnalyticsCard(
              'Total Income',
              '₹${totalIncome.toStringAsFixed(2)}',
              color: Colors.orange.shade50,
            ),
          ],
        ),
        // 📌 Download Yearly Report Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: Icon(Icons.picture_as_pdf),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              padding: EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            label: Text(
              "Download Yearly Report",
              style: TextStyle(color: Colors.white),
            ),
            onPressed: () async {
              final entries = db.billsForYear(year);
              final analytics = db.computeYearlyIncomeAnalytics(entries);

              await PdfService().generateYearlyReport(
                year: year,
                bills: entries
                    .map((e) => MapEntry(e.key as int, e.value))
                    .toList(),
                analytics: analytics,
              );

              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Yearly Report Downloaded!")),
              );
            },
          ),
        ),

        const SizedBox(height: 18),
        SizedBox(
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: months.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final m = months[i];
              return _MonthChip(
                monthLabel: db.displayMonth(m),
                paidCount: entries
                    .where((e) => e.value.month == m && e.value.isPaid)
                    .length,
                unpaidCount: entries
                    .where((e) => e.value.month == m && !e.value.isPaid)
                    .length,
                selected: selectedMonth == m,
                onTapView: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BillsByPeriodScreen(year: year, month: m),
                    ),
                  );
                },
                onTapSelect: () {
                  setState(() {
                    selectedMonth = selectedMonth == m ? null : m;
                  });
                },
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.45,
          child: selectedMonth == null
              ? _YearBillList(yearEntries: entries)
              : _MonthBillList(month: selectedMonth!),
        ),
      ],
    );
  }

  // GLASS UI HELPERS...
  Widget _glassSummary(String label, String value,
      {Color? color, IconData? icon}) {
    return _GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) Icon(icon, color: color ?? Colors.teal),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[800], fontSize: 13),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassAnalyticsCard(String title, String value, {Color? color}) {
    return _GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: Colors.grey[800], fontSize: 13),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _outlineGlassButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: _GlassCard(
        border: Border.all(color: Colors.teal.shade100),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        child: Row(children: [
          Icon(icon, color: Colors.teal),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: Colors.teal)),
        ]),
      ),
    );
  }
}

// -----------------------------------------------------------
// YEAR CARD
class _YearCard extends StatelessWidget {
  final String year;
  final int total;
  final int paidCount;
  final double paidAmount;
  final int unpaidCount;
  final double unpaidAmount;
  final bool selected;

  const _YearCard({
    required this.year,
    required this.total,
    required this.paidCount,
    required this.paidAmount,
    required this.unpaidCount,
    required this.unpaidAmount,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      border: selected
          ? Border.all(color: Colors.teal, width: 2)
          : Border.all(color: Colors.teal.withValues(alpha: 0.3)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            year,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 10),
          Text(
            'Bills: $total',
            style: TextStyle(color: Colors.grey[700], fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '$paidCount✓',
                  style: TextStyle(fontSize: 10, color: Colors.green.shade700),
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '$unpaidCount✗',
                  style: TextStyle(fontSize: 10, color: Colors.red.shade700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------
// YEAR BILL LIST
class _YearBillList extends StatelessWidget {
  final List<MapEntry<dynamic, dynamic>> yearEntries;
  const _YearBillList({required this.yearEntries});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context);

    return ValueListenableBuilder(
      valueListenable: db.billsListenable(),
      builder: (_, __, ___) {
        if (yearEntries.isEmpty) {
          return const Center(
            child: Text('No bills for selection',
                style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.separated(
          itemCount: yearEntries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, idx) {
            final entry = yearEntries[idx];
            final key = entry.key as int;
            final bill = entry.value;
            return DashboardBillTile(billKey: key, bill: bill);
          },
        );
      },
    );
  }
}

// -----------------------------------------------------------
// MONTH BILL LIST
class _MonthBillList extends StatelessWidget {
  final String month;

  const _MonthBillList({required this.month});

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context);

    return ValueListenableBuilder(
      valueListenable: db.billsListenable(),
      builder: (_, __, ___) {
        final updatedEntries = db.billsForMonth(month);

        if (updatedEntries.isEmpty) {
          return const Center(
            child: Text('No bills for this month',
                style: TextStyle(color: Colors.grey)),
          );
        }

        return ListView.builder(
          itemCount: updatedEntries.length,
          itemBuilder: (_, i) {
            final key = updatedEntries[i].key as int;
            final bill = updatedEntries[i].value;
            return DashboardBillTile(billKey: key, bill: bill);
          },
        );
      },
    );
  }
}

// -----------------------------------------------------------
// -----------------------------------------------------------
class DashboardBillTile extends StatelessWidget {
  final int billKey;
  final Bill bill;

  const DashboardBillTile({
    super.key,
    required this.billKey,
    required this.bill,
  });

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DbService>(context, listen: false);
    final paid = bill.isPaid;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: paid
            ? Colors.green.withValues(alpha: 0.08)
            : Colors.red.withValues(alpha: 0.08),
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
                Text(bill.customerName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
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
                const SizedBox(height: 6),
              ],
            ),
          ),

          // 🔹 ACTION BUTTONS COLUMN
          Column(
            children: [
              // PAID / UNPAID toggle
              GestureDetector(
                onTap: () async {
                  await db.togglePaid(billKey);
                },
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
                      Text(paid ? "PAID" : "UNPAID",
                          style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // ✏️ EDIT BUTTON — INSERTED HERE
              IconButton(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onPressed: () {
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
              ),

              const SizedBox(height: 8),

              // 📌 RECEIPT BUTTON
              if (paid)
                GestureDetector(
                  onTap: () async {
                    await PdfService().generateReceipt(
                      billKey: billKey,
                      bill: bill,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Receipt downloaded!")),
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
                        Text("Receipt",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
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

class _MonthChip extends StatelessWidget {
  final String monthLabel;
  final int paidCount;
  final int unpaidCount;
  final bool selected;
  final VoidCallback onTapView;
  final VoidCallback onTapSelect;

  const _MonthChip({
    required this.monthLabel,
    required this.paidCount,
    required this.unpaidCount,
    required this.selected,
    required this.onTapView,
    required this.onTapSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        onTapSelect(); // highlight chip
        onTapView(); // navigate to month pdf view
      },
      child: _GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: selected
            ? Border.all(color: Colors.teal, width: 2)
            : Border.all(color: Colors.teal.withValues(alpha: 0.3)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              monthLabel,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$paidCount✓',
                    style:
                        TextStyle(fontSize: 11, color: Colors.green.shade700),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '$unpaidCount✗',
                    style: TextStyle(fontSize: 11, color: Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------
// Beautiful Glass Container
class _GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BoxBorder? border;

  const _GlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    const borderRadius = 14.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: border ??
                Border.all(color: Colors.white.withValues(alpha: 0.12)),
            color: Colors.white.withValues(alpha: 0.16),
          ),
          child: child,
        ),
      ),
    );
  }
}
