import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_file/open_file.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../models/bill.dart';
import '../models/expense.dart';
import 'package:pdf/pdf.dart';

class PdfService {
  final NumberFormat formatter = NumberFormat('#,##0.00');

  Future<pw.Font> _regularFont() async =>
      pw.Font.ttf((await rootBundle.load("assets/fonts/NotoSans-Regular.ttf")));

  Future<pw.Font> _boldFont() async =>
      pw.Font.ttf((await rootBundle.load("assets/fonts/NotoSans-Bold.ttf")));

  String money(dynamic v) => "₹${formatter.format((v ?? 0).toDouble())}";

  pw.TableRow row(pw.TextStyle style, String label, String value) {
    return pw.TableRow(
      children: [
        pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text(label, style: style)),
        pw.Padding(
            padding: const pw.EdgeInsets.all(8),
            child: pw.Text(value, style: style)),
      ],
    );
  }

  // ============================================================
  // MONTHLY BILL REPORT
  // ============================================================
  Future<File> generateMonthlyReport({
    required String month,
    required List<MapEntry<dynamic, Bill>> bills,
    required Map<String, dynamic> analytics,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final readableMonth =
        DateFormat("MMMM yyyy").format(DateFormat("yyyy-MM").parse(month));

    final body = pw.TextStyle(font: regular, fontSize: 12);
    final heading = pw.TextStyle(font: bold, fontSize: 14);

    final paidBills = bills.where((e) => e.value.isPaid).toList();
    final unpaidBills = bills.where((e) => !e.value.isPaid).toList();

    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          // TITLE
          pw.Center(
            child: pw.Text(
              "Monthly Billing Report — $readableMonth",
              style: pw.TextStyle(font: bold, fontSize: 22),
            ),
          ),

          pw.SizedBox(height: 20),

          // SUMMARY
          pw.Table(border: pw.TableBorder.all(), children: [
            row(body, "Total Bills", analytics['total'].toString()),
            row(
              body,
              "Paid Bills",
              "${analytics['paidCount']} (${money(analytics['paidAmount'])})",
            ),
            row(
              body,
              "Unpaid Bills",
              "${analytics['unpaidCount']} (${money(analytics['unpaidAmount'])})",
            ),
            row(
              body,
              "Collection Rate",
              "${(analytics['collectionRate'] ?? 0).toStringAsFixed(1)}%",
            ),
          ]),

          pw.SizedBox(height: 25),

          // ======================
          // PAID BILLS SECTION
          // ======================
          pw.Text("Paid Bills", style: heading),
          pw.SizedBox(height: 8),

          if (paidBills.isEmpty)
            pw.Text("No paid bills for this month.", style: body)
          else
            pw.TableHelper.fromTextArray(
              cellStyle: body,
              headerStyle: heading,
              columnWidths: {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(2),
                2: pw.FlexColumnWidth(1.5),
                3: pw.FlexColumnWidth(2),
              },
              headers: ["Name", "Phone", "Amount", "Paid Date"],
              data: paidBills.map((e) {
                final b = e.value;
                return [
                  b.customerName,
                  b.phone,
                  money(b.amount),
                  b.paidAt != null
                      ? DateFormat("dd/MM/yyyy").format(b.paidAt!)
                      : "-",
                ];
              }).toList(),
            ),

          pw.SizedBox(height: 25),

          // ======================
          // UNPAID BILLS SECTION
          // ======================
          pw.Text("Unpaid Bills", style: heading),
          pw.SizedBox(height: 8),

          if (unpaidBills.isEmpty)
            pw.Text("No unpaid bills for this month.", style: body)
          else
            pw.TableHelper.fromTextArray(
              cellStyle: body,
              headerStyle: heading,
              columnWidths: {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(2),
                2: pw.FlexColumnWidth(1.5),
              },
              headers: ["Name", "Phone", "Amount"],
              data: unpaidBills.map((e) {
                final b = e.value;
                return [
                  b.customerName,
                  b.phone,
                  money(b.amount),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return _save(pdf, "$month-monthly-report.pdf");
  }

  // ============================================================
  // FILTERED MONTHLY (Varisankhya / Donation)
  // ============================================================
  Future<File> generateIncomeTypeMonthlyReport({
    required String month,
    required List<MapEntry<dynamic, Bill>> bills,
    required String type,
    required Map<String, dynamic> analytics,
  }) async {
    final filtered = bills.where((e) => e.value.incomeType == type).toList();

    final paidBills = filtered.where((e) => e.value.isPaid).toList();
    final unpaidBills = filtered.where((e) => !e.value.isPaid).toList();

    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final readableMonth =
        DateFormat("MMMM yyyy").format(DateFormat("yyyy-MM").parse(month));

    final body = pw.TextStyle(font: regular, fontSize: 12);
    final heading = pw.TextStyle(font: bold, fontSize: 14);

    // ✅ NEW: colored styles (only addition)
    final paidStyle = pw.TextStyle(
      font: bold,
      fontSize: 14,
      color: PdfColors.green,
    );

    final unpaidStyle = pw.TextStyle(
      font: bold,
      fontSize: 14,
      color: PdfColors.red,
    );

    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Center(
            child: pw.Text(
              "THANAL CHARITY KUDUMBAM",
              style: pw.TextStyle(font: regular, fontSize: 25),
            ),
          ),

          pw.Center(
            child: pw.Text(
              "$type Monthly Report — $readableMonth",
              style: pw.TextStyle(font: bold, fontSize: 18),
            ),
          ),

          pw.SizedBox(height: 20),

          // ================= SUMMARY =================
          pw.Table(border: pw.TableBorder.all(), children: [
            row(body, "Total Bills", filtered.length.toString()),
            row(body, "Paid Bills", paidBills.length.toString()),
            row(body, "Unpaid Bills", unpaidBills.length.toString()),
          ]),

          // ================= PAID BILLS =================
          pw.SizedBox(height: 25),
          pw.Text("Paid Bills", style: pw.TextStyle(font: bold, fontSize: 18)),
          pw.SizedBox(height: 10),

          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(1.5),
            },
            children: [
              // Header (unchanged look)
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Name", style: heading),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Phone", style: heading),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Amount", style: heading),
                  ),
                ],
              ),

              // Data (GREEN)
              ...paidBills.map((e) {
                final b = e.value;
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(b.customerName, style: paidStyle),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(b.phone, style: paidStyle),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(money(b.amount), style: paidStyle),
                    ),
                  ],
                );
              }),
            ],
          ),

          // ================= UNPAID BILLS =================
          pw.SizedBox(height: 25),
          pw.Text("Unpaid Bills",
              style: pw.TextStyle(font: bold, fontSize: 18)),
          pw.SizedBox(height: 10),

          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
            },
            children: [
              // Header (unchanged look)
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Name", style: heading),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Phone", style: heading),
                  ),
                ],
              ),

              // Data (RED)
              ...unpaidBills.map((e) {
                final b = e.value;
                return pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(b.customerName, style: unpaidStyle),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(b.phone, style: unpaidStyle),
                    ),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );

    return _save(pdf, "$month-$type-report.pdf");
  }

  // ============================================================
  // ✅ COMBINED MONTHLY INCOME REPORT (Varisankhya + Donation)
  // ============================================================
  Future<File> generateCombinedIncomeReport({
    required String month,
    required List<MapEntry<dynamic, Bill>> bills,
    required Map<String, dynamic> analytics,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final readableMonth =
        DateFormat("MMMM yyyy").format(DateFormat("yyyy-MM").parse(month));

    final body = pw.TextStyle(font: regular, fontSize: 12);
    final heading = pw.TextStyle(font: bold, fontSize: 14);

    // ✅ NEW: color styles (only addition)
    final paidStyle = pw.TextStyle(
      font: bold,
      fontSize: 12,
      color: PdfColors.green,
    );

    final unpaidStyle = pw.TextStyle(
      font: bold,
      fontSize: 12,
      color: PdfColors.red,
    );

    final paidBills = bills.where((e) => e.value.isPaid).toList();
    final unpaidBills = bills.where((e) => !e.value.isPaid).toList();

    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          // ================= TITLE =================
          pw.Center(
            child: pw.Text(
              "THANAL CHARITY KUDUMBAM",
              style: pw.TextStyle(font: regular, fontSize: 25),
            ),
          ),
          pw.Center(
            child: pw.Text(
              "Combined Income Report — $readableMonth",
              style: pw.TextStyle(font: bold, fontSize: 18),
            ),
          ),

          pw.SizedBox(height: 18),

          // ================= SUMMARY =================
          pw.Table(border: pw.TableBorder.all(), children: [
            row(body, "Total Bills", (analytics['totalCount'] ?? 0).toString()),
            row(body, "Total Billed", money(analytics['totalBilled'])),
            row(body, "Varisankhya Collected", money(analytics['var'])),
            row(body, "Donation Collected", money(analytics['don'])),
            row(body, "Total Collected", money(analytics['combined'])),
            row(body, "Outstanding", money(analytics['outstanding'])),
          ]),

          pw.SizedBox(height: 25),

          // ================= PAID BILLS =================
          pw.Text("Paid Bills", style: heading),
          pw.SizedBox(height: 8),

          if (paidBills.isEmpty)
            pw.Text("No paid bills for this month.", style: body)
          else
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(2),
                2: pw.FlexColumnWidth(1.5),
              },
              children: [
                // Header (unchanged)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text("Name", style: heading),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text("Income Type", style: heading),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text("Amount", style: heading),
                    ),
                  ],
                ),

                // Data (GREEN)
                ...paidBills.map((e) {
                  final b = e.value;
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(b.customerName, style: paidStyle),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(b.incomeType, style: paidStyle),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(money(b.amount), style: paidStyle),
                      ),
                    ],
                  );
                }),
              ],
            ),

          pw.SizedBox(height: 25),

          // ================= UNPAID BILLS =================
          pw.Text("Unpaid Bills", style: heading),
          pw.SizedBox(height: 8),

          if (unpaidBills.isEmpty)
            pw.Text("No unpaid bills for this month.", style: body)
          else
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(2),
              },
              children: [
                // Header (unchanged)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text("Name", style: heading),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text("Income Type", style: heading),
                    ),
                  ],
                ),

                // Data (RED)
                ...unpaidBills.map((e) {
                  final b = e.value;
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(b.customerName, style: unpaidStyle),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(b.incomeType, style: unpaidStyle),
                      ),
                    ],
                  );
                }),
              ],
            ),
        ],
      ),
    );

    return _save(pdf, "$month-combined-income.pdf");
  }

  // ============================================================
  // YEARLY BILLING REPORT
  // ============================================================
  Future<File> generateYearlyReport({
    required String year,
    required List<MapEntry<dynamic, Bill>> bills,
    required Map<String, dynamic> analytics,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final body = pw.TextStyle(font: regular, fontSize: 12);
    final heading = pw.TextStyle(font: bold, fontSize: 14);

    // ✅ NEW: color styles (only addition)
    final paidStyle = pw.TextStyle(
      font: bold,
      fontSize: 12,
      color: PdfColors.green,
    );

    final unpaidStyle = pw.TextStyle(
      font: bold,
      fontSize: 12,
      color: PdfColors.red,
    );

    final sortedBills = [...bills]..sort((a, b) {
        final monthCompare = a.value.month.compareTo(b.value.month);
        if (monthCompare != 0) return monthCompare;
        return a.value.createdAt.compareTo(b.value.createdAt);
      });
    final paidBills =
        sortedBills.where((e) => e.value.status == BillStatus.paid).toList();
    final unpaidBills =
        sortedBills.where((e) => e.value.status != BillStatus.paid).toList();

    pdf.addPage(
      pw.MultiPage(
        build: (_) => [
          // ================= TITLE =================
          pw.Center(
            child: pw.Text(
              "THANAL CHARITY KUDUMBAM",
              style: pw.TextStyle(font: regular, fontSize: 25),
            ),
          ),
          pw.Center(
            child: pw.Text(
              "Yearly Billing Report — $year",
              style: pw.TextStyle(font: bold, fontSize: 18),
            ),
          ),

          pw.SizedBox(height: 20),

          // ================= SUMMARY =================
          pw.Table(border: pw.TableBorder.all(), children: [
            row(body, "Total Bills", analytics['totalBills'].toString()),
            row(
              body,
              "Paid Bills",
              "${analytics['paidCount']} (${money(analytics['paidAmount'])})",
            ),
            row(
              body,
              "Unpaid Bills",
              "${analytics['unpaidCount']} (${money(analytics['unpaidAmount'])})",
            ),
            row(body, "Total Billed", money(analytics['totalBilled'])),
            row(
              body,
              "Varisankhya Collected",
              money(analytics['varIncome']),
            ),
            row(body, "Donation Collected", money(analytics['donIncome'])),
            row(
              body,
              "Total Collected",
              money(analytics['totalYearIncome']),
            ),
          ]),

          // =========================
          // PAID BILLS SECTION
          // =========================
          pw.SizedBox(height: 30),
          pw.Text("Paid Bills", style: pw.TextStyle(font: bold, fontSize: 18)),
          pw.SizedBox(height: 10),

          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(1.5),
              4: pw.FlexColumnWidth(2),
            },
            children: [
              // Header (unchanged)
              pw.TableRow(children: [
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Name", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Phone", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Month", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Amount", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Income Type", style: heading)),
              ]),

              // Data (GREEN)
              ...paidBills.map((e) {
                final b = e.value;
                return pw.TableRow(children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.customerName, style: paidStyle),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.phone, style: paidStyle),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(
                      DateFormat('MMMM yyyy')
                          .format(DateFormat('yyyy-MM').parse(b.month)),
                      style: paidStyle,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(money(b.amount), style: paidStyle),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.incomeType, style: paidStyle),
                  ),
                ]);
              }),
            ],
          ),

          // =========================
          // UNPAID BILLS SECTION
          // =========================
          pw.SizedBox(height: 30),
          pw.Text("Unpaid Bills",
              style: pw.TextStyle(font: bold, fontSize: 18)),
          pw.SizedBox(height: 10),

          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(2),
              2: pw.FlexColumnWidth(2),
              3: pw.FlexColumnWidth(2),
            },
            children: [
              // Header (unchanged)
              pw.TableRow(children: [
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Name", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Phone", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Month", style: heading)),
                pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text("Income Type", style: heading)),
              ]),

              // Data (RED)
              ...unpaidBills.map((e) {
                final b = e.value;
                return pw.TableRow(children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.customerName, style: unpaidStyle),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.phone, style: unpaidStyle),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(
                      DateFormat('MMMM yyyy')
                          .format(DateFormat('yyyy-MM').parse(b.month)),
                      style: unpaidStyle,
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(6),
                    child: pw.Text(b.incomeType, style: unpaidStyle),
                  ),
                ]);
              }),
            ],
          ),
        ],
      ),
    );

    return _save(pdf, "Yearly-Report-$year.pdf");
  }

  // ============================================================
  // MONTHLY EXPENSE REPORT
  // ============================================================
  Future<File> generateMonthlyExpenseReport({
    required String month,
    required List<MapEntry<dynamic, Expense>> expenses,
    required double totalExpense,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final readableMonth =
        DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(month));

    final text = pw.TextStyle(font: regular, fontSize: 12);
    final boldText = pw.TextStyle(font: bold, fontSize: 14);

    pdf.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Center(
            child: pw.Text("Monthly Expense Report — $readableMonth",
                style: pw.TextStyle(font: bold, fontSize: 22)),
          ),
          pw.SizedBox(height: 20),
          pw.Table(border: pw.TableBorder.all(), children: [
            row(text, "Total Entries", expenses.length.toString()),
            row(text, "Total Expense", money(totalExpense)),
          ]),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            cellStyle: text,
            headerStyle: boldText,
            columnWidths: {
              0: pw.FlexColumnWidth(1),
              1: pw.FlexColumnWidth(1.2),
              2: pw.FlexColumnWidth(2.5),
              3: pw.FlexColumnWidth(3.5),
              4: pw.FlexColumnWidth(1.2),
            },
            headers: ["CHR#", "Date", "Particulars", "Details", "Amount"],
            data: expenses.map((e) {
              final x = e.value;
              return [
                x.chrNo,
                DateFormat('dd/MM/yyyy').format(x.date),
                x.particulars,
                x.details,
                money(x.amount),
              ];
            }).toList(),
          )
        ],
      ),
    );

    return _save(pdf, "$month-expenses.pdf");
  }

  // ============================================================
  // YEARLY EXPENSE REPORT
  // ============================================================
  Future<File> generateYearlyExpenseReport({
    required String year,
    required List<MapEntry<dynamic, Expense>> expenses,
    required double totalExpense,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final text = pw.TextStyle(font: regular, fontSize: 12);
    final boldText = pw.TextStyle(font: bold, fontSize: 14);

    pdf.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Center(
            child: pw.Text("Yearly Expense Report — $year",
                style: pw.TextStyle(font: bold, fontSize: 22)),
          ),
          pw.SizedBox(height: 20),
          pw.Table(border: pw.TableBorder.all(), children: [
            row(text, "Total Entries", expenses.length.toString()),
            row(text, "Total Expense", money(totalExpense)),
          ]),
          pw.SizedBox(height: 20),
          pw.TableHelper.fromTextArray(
            cellStyle: text,
            headerStyle: boldText,
            columnWidths: {
              0: pw.FlexColumnWidth(1),
              1: pw.FlexColumnWidth(1.2),
              2: pw.FlexColumnWidth(2.5),
              3: pw.FlexColumnWidth(3.5),
              4: pw.FlexColumnWidth(1.2),
            },
            headers: ["CHR#", "Date", "Particulars", "Details", "Amount"],
            data: expenses.map((e) {
              final x = e.value;
              return [
                x.chrNo,
                DateFormat('dd/MM/yyyy').format(x.date),
                x.particulars,
                x.details,
                money(x.amount),
              ];
            }).toList(),
          )
        ],
      ),
    );

    return _save(pdf, "expenses-$year.pdf");
  }

  // ============================================================
  // NET INCOME REPORT
  // ============================================================
  Future<File> generateNetIncomeReport({
    required String month,
    required double income,
    required double expense,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();
    final bold = await _boldFont();

    final readableMonth =
        DateFormat('MMMM yyyy').format(DateFormat('yyyy-MM').parse(month));

    final text = pw.TextStyle(font: regular, fontSize: 12);
    final boldText = pw.TextStyle(font: bold, fontSize: 14);

    final net = income - expense;

    pdf.addPage(
      pw.MultiPage(
        build: (ctx) => [
          pw.Center(
            child: pw.Text("Net Income Report — $readableMonth",
                style: pw.TextStyle(font: bold, fontSize: 22)),
          ),
          pw.SizedBox(height: 18),
          pw.Table(border: pw.TableBorder.all(), children: [
            row(text, "Total Income", money(income)),
            row(text, "Total Expenses", money(expense)),
            row(boldText, "Net Income", money(net)),
          ]),
        ],
      ),
    );

    return _save(pdf, "$month-net-income.pdf");
  }

  // ============================================================
  // RECEIPT
  // ============================================================
  Future<File> generateReceipt({
    required int billKey,
    required Bill bill,
  }) async {
    final pdf = pw.Document();
    final regular = await _regularFont();

    final titleStyle = pw.TextStyle(
      font: regular,
      fontSize: 22,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.blue900,
    );

    final labelStyle = pw.TextStyle(
      font: regular,
      fontSize: 13,
      color: PdfColors.grey800,
    );

    final valueStyle = pw.TextStyle(
      font: regular,
      fontSize: 14,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.black,
    );

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) {
          return pw.Stack(
            children: [
              // ================= GRADIENT BACKGROUND =================
              pw.Container(
                width: double.infinity,
                height: double.infinity,
                decoration: pw.BoxDecoration(
                  gradient: pw.LinearGradient(
                    begin: pw.Alignment.topLeft,
                    end: pw.Alignment.bottomRight,
                    colors: [
                      PdfColor.fromHex('#E3F2FD'), // Light blue
                      PdfColor.fromHex('#BBDEFB'), // Mid blue
                      PdfColor.fromHex('#90CAF9'), // Deeper blue
                    ],
                  ),
                ),
              ),

              // ================= RECEIPT CARD =================
              pw.Padding(
                padding: const pw.EdgeInsets.all(36),
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(28),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(16),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // -------- HEADER --------
                      pw.Center(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              "THANAL CHARITY KUDUMBAM",
                              style: titleStyle,
                            ),
                            pw.SizedBox(height: 6),
                            pw.Text(
                              "Payment Receipt",
                              style: pw.TextStyle(
                                font: regular,
                                fontSize: 14,
                                color: PdfColors.blueGrey,
                              ),
                            ),
                          ],
                        ),
                      ),

                      pw.SizedBox(height: 24),
                      pw.Divider(color: PdfColors.blue100),

                      // -------- RECEIPT DETAILS --------
                      pw.SizedBox(height: 16),
                      _row("Receipt No", "$billKey", labelStyle, valueStyle),
                      _row("Name", bill.customerName, labelStyle, valueStyle),
                      _row("Phone", bill.phone, labelStyle, valueStyle),

                      pw.SizedBox(height: 18),
                      pw.Divider(color: PdfColors.blue100),

                      // -------- PAYMENT DETAILS --------
                      pw.SizedBox(height: 16),
                      _row("Reason", bill.incomeType, labelStyle, valueStyle),

                      _row(
                        "Month",
                        DateFormat('MMMM yyyy')
                            .format(DateFormat('yyyy-MM').parse(bill.month))
                            .toUpperCase(),
                        labelStyle,
                        valueStyle,
                      ),

                      _row(
                        "Amount Paid",
                        money(bill.amount),
                        labelStyle,
                        pw.TextStyle(
                          font: regular,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.green800,
                        ),
                      ),

                      _row(
                        "Paid Date",
                        bill.paidAt != null
                            ? DateFormat('dd MMM yyyy, hh:mm a')
                                .format(bill.paidAt!)
                            : "Not Paid",
                        labelStyle,
                        valueStyle,
                      ),

                      pw.Spacer(),

                      // -------- FOOTER --------
                      pw.Divider(color: PdfColors.blue100),
                      pw.SizedBox(height: 12),
                      pw.Center(
                        child: pw.Text(
                          "Thank you for your valuable support 💙",
                          style: pw.TextStyle(
                            font: regular,
                            fontSize: 13,
                            color: PdfColors.blueGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return _save(pdf, "receipt-$billKey.pdf");
  }

// ================= HELPER ROW =================
  pw.Widget _row(
    String label,
    String value,
    pw.TextStyle labelStyle,
    pw.TextStyle valueStyle,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: labelStyle),
          pw.Text(value, style: valueStyle),
        ],
      ),
    );
  }

  // ============================================================
  // SAVE FILE
  // ============================================================
  Future<File> _save(pw.Document pdf, String filename) async {
    final dir = await _getDownloadsFolder();
    final file = File("${dir.path}/$filename");

    await file.writeAsBytes(await pdf.save(), flush: true);
    await OpenFile.open(file.path);

    return file;
  }

  // ============================================================
  // DETECT DOWNLOADS FOLDER
  // ============================================================
  Future<Directory> _getDownloadsFolder() async {
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) {
        if (!await downloads.exists()) {
          await downloads.create(recursive: true);
        }
        return downloads;
      }
    } on Exception {
      // Some platforms do not expose a public Downloads directory.
    }

    final documents = await getApplicationDocumentsDirectory();
    if (!await documents.exists()) {
      await documents.create(recursive: true);
    }
    return documents;
  }
}
