import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/customer.dart';
import '../models/bill.dart';
import '../models/expense.dart';
import 'package:intl/intl.dart';

class DbService {
  final Box<Customer> _customers = Hive.box<Customer>('customers');
  final Box<Bill> _bills = Hive.box<Bill>('bills');
  final Box<Expense> _expenses = Hive.box<Expense>('expenses');

  // ===========================
  // CUSTOMER SECTION
  // ===========================

  Future<int> addCustomer(Customer c) async => _customers.add(c);

  List<MapEntry<dynamic, Customer>> allCustomersList() =>
      _customers.toMap().entries.toList().reversed.toList();

  ValueListenable<Box<Customer>> customersListenable() =>
      _customers.listenable();

  Customer? getCustomerByKey(int key) => _customers.get(key);

  Future<void> deleteCustomer(int key) async {
    final billsToDelete = _bills
        .toMap()
        .entries
        .where((e) => e.value.customerId == key.toString())
        .toList();

    for (var b in billsToDelete) {
      await _bills.delete(b.key);
    }

    await _customers.delete(key);
  }

  // ===========================
  // BILL SECTION
  // ===========================

  Future<int> addBill(Bill b) async => _bills.add(b);

  Future<void> updateBill(int key, Bill bill) async => _bills.put(key, bill);

  Future<void> deleteBill(int key) async => _bills.delete(key);

  ValueListenable<Box<Bill>> billsListenable() => _bills.listenable();

  List<MapEntry<dynamic, Bill>> allBillsList() =>
      _bills.toMap().entries.toList().reversed.toList();

  Future<void> togglePaid(int key) async {
    final b = _bills.get(key);
    if (b != null) {
      if (b.status == 'paid') {
        b.status = 'unpaid';
        b.paidAt = null;
      } else {
        b.status = 'paid';
        b.paidAt = DateTime.now();
      }
      await _bills.put(key, b);
    }
  }

  // ===========================
  // BILL FILTER HELPERS
  // ===========================

  List<MapEntry<dynamic, Bill>> billsForYear(String year) =>
      allBillsList().where((e) => e.value.month.startsWith(year)).toList();

  List<MapEntry<dynamic, Bill>> billsForMonth(String m) =>
      allBillsList().where((e) => e.value.month == m).toList();

  List<String> monthsInYear(String year) {
    final set = <String>{};
    for (var b in _bills.values) {
      if (b.month.startsWith(year)) set.add(b.month);
    }
    final list = set.toList()..sort();
    return list;
  }

  // ===========================
  // BILL ANALYTICS
  // ===========================

  Map<String, dynamic> computeAnalytics(List<MapEntry<dynamic, Bill>> list) {
    final total = list.length;

    final paidList = list.where((e) => e.value.status == 'paid').toList();
    final unpaidList = list.where((e) => e.value.status != 'paid').toList();

    final paidAmount = paidList.fold(0.0, (s, e) => s + e.value.amount);
    final unpaidAmount = unpaidList.fold(0.0, (s, e) => s + e.value.amount);

    final totalAmount = paidAmount + unpaidAmount;
    final collectionRate =
        totalAmount == 0 ? 0 : (paidAmount / totalAmount) * 100;

    return {
      'total': total,
      'paidCount': paidList.length,
      'unpaidCount': unpaidList.length,
      'paidAmount': paidAmount,
      'unpaidAmount': unpaidAmount,
      'collectionRate': collectionRate,
    };
  }

  // Dual income analytics for combined reports
  Map<String, dynamic> computeDualIncomeAnalytics(
      List<MapEntry<dynamic, Bill>> list) {
    final varisankhya =
        list.where((e) => e.value.incomeType == "Varisankhya").toList();
    final donation =
        list.where((e) => e.value.incomeType == "Donation").toList();

    final varIncome = varisankhya.fold(0.0, (sum, e) => sum + e.value.amount);
    final donIncome = donation.fold(0.0, (sum, e) => sum + e.value.amount);

    return {
      'var': varIncome,
      'don': donIncome,
      'combined': varIncome + donIncome,
      'varCount': varisankhya.length,
      'donCount': donation.length,
      'totalCount': list.length,
    };
  }

  // Unchanged yearly analytics (PDF relies on structure)
  Map<String, dynamic> computeYearlyIncomeAnalytics(
      List<MapEntry<dynamic, Bill>> list) {
    final varBills =
        list.where((e) => e.value.incomeType == "Varisankhya").toList();
    final donBills =
        list.where((e) => e.value.incomeType == "Donation").toList();

    final varIncome = varBills.fold(0.0, (s, e) => s + e.value.amount);
    final donIncome = donBills.fold(0.0, (s, e) => s + e.value.amount);

    final paidList = list.where((e) => e.value.status == "paid").toList();
    final unpaidList = list.where((e) => e.value.status != "paid").toList();

    final paidAmount = paidList.fold(0.0, (s, e) => s + e.value.amount);
    final unpaidAmount = unpaidList.fold(0.0, (s, e) => s + e.value.amount);

    final totalAmount = paidAmount + unpaidAmount;
    final collectionRate =
        totalAmount == 0 ? 0 : (paidAmount / totalAmount) * 100;

    return {
      "totalBills": list.length,
      "paidCount": paidList.length,
      "unpaidCount": unpaidList.length,
      "paidAmount": paidAmount,
      "unpaidAmount": unpaidAmount,
      "collectionRate": collectionRate,
      "varIncome": varIncome,
      "donIncome": donIncome,
      "totalYearIncome": varIncome + donIncome,
    };
  }

  // Month formatter
  String displayMonth(String ym) {
    try {
      final dt = DateFormat('yyyy-MM').parse(ym);
      return DateFormat('MMMM yyyy').format(dt);
    } catch (_) {
      return ym;
    }
  }

  // ===========================
  // EXPENSE SECTION
  // ===========================

  // Live updates
  ValueListenable<Box<Expense>> expensesListenable() => _expenses.listenable();

  Future<int> addExpense(Expense e) async => _expenses.add(e);

  List<MapEntry<dynamic, Expense>> allExpenses() =>
      _expenses.toMap().entries.toList().reversed.toList();

  List<MapEntry<dynamic, Expense>> getExpenses() => allExpenses();

  List<MapEntry<dynamic, Expense>> expensesForChr(String chr) =>
      allExpenses().where((e) => e.value.chrNo == chr).toList();

  List<MapEntry<dynamic, Expense>> expensesForMonth(String ym) => allExpenses()
      .where((e) =>
          "${e.value.date.year}-${e.value.date.month.toString().padLeft(2, '0')}" ==
          ym)
      .toList();

  List<MapEntry<dynamic, Expense>> expensesForYear(String yr) =>
      allExpenses().where((e) => e.value.date.year.toString() == yr).toList();

  double totalExpense(List<MapEntry<dynamic, Expense>> list) =>
      list.fold(0.0, (s, e) => s + e.value.amount);

  // Simple expense analytics (used in future reports if needed)
  Map<String, dynamic> computeExpenseAnalytics(
      List<MapEntry<dynamic, Expense>> list) {
    final total = totalExpense(list);
    return {
      "totalExpenses": total,
      "count": list.length,
    };
  }

  // UPDATE EXPENSE
  Future<void> updateExpense(int key, Expense updated) async {
    await _expenses.put(key, updated);
  }

// DELETE EXPENSE
  Future<void> deleteExpense(int key) async {
    await _expenses.delete(key);
  }

  Future<void> updateCustomer(int key, Customer updated) async {
    await _customers.put(key, updated);
  }
}
