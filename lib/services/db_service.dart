import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../models/customer.dart';
import '../models/bill.dart';
import '../models/expense.dart';

class DbService {
  final Box<Customer> _customers;
  final Box<Bill> _bills;
  final Box<Expense> _expenses;

  DbService({
    Box<Customer>? customersBox,
    Box<Bill>? billsBox,
    Box<Expense>? expensesBox,
  })  : _customers = customersBox ?? Hive.box<Customer>('customers'),
        _bills = billsBox ?? Hive.box<Bill>('bills'),
        _expenses = expensesBox ?? Hive.box<Expense>('expenses');

  // ===========================
  // CUSTOMER SECTION
  // ===========================

  Future<int> addCustomer(Customer c) async => _customers.add(c);

  List<MapEntry<dynamic, Customer>> allCustomersList() =>
      _customers.toMap().entries.toList().reversed.toList();

  ValueListenable<Box<Customer>> customersListenable() =>
      _customers.listenable();

  Customer? getCustomerByKey(int key) => _customers.get(key);

  bool customerPhoneExists(String phone, {int? excludingKey}) {
    final normalizedPhone = phone.trim();
    return _customers.toMap().entries.any(
          (entry) =>
              entry.key != excludingKey &&
              entry.value.phone.trim() == normalizedPhone,
        );
  }

  Future<void> deleteCustomer(int key) async {
    final billKeysToDelete = _bills
        .toMap()
        .entries
        .where((e) => e.value.customerId == key.toString())
        .map((e) => e.key)
        .toList();

    if (billKeysToDelete.isNotEmpty) {
      await _bills.deleteAll(billKeysToDelete);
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
      if (b.isPaid) {
        b.status = BillStatus.unpaid;
        b.paidAt = null;
      } else {
        b.status = BillStatus.paid;
        b.paidAt = DateTime.now();
      }
      await _bills.put(key, b);
    }
  }

  // ===========================
  // BILL FILTER HELPERS
  // ===========================

  List<MapEntry<dynamic, Bill>> filterBills({
    String? year,
    String? month,
    int? customerKey,
  }) {
    final entries = allBillsList().where((entry) {
      final bill = entry.value;
      if (customerKey != null && bill.customerId != customerKey.toString()) {
        return false;
      }
      if (year != null && !bill.month.startsWith(year)) {
        return false;
      }
      if (month != null && bill.month != month) {
        return false;
      }
      return true;
    }).toList();

    entries.sort((a, b) => b.value.createdAt.compareTo(a.value.createdAt));
    return entries;
  }

  List<MapEntry<dynamic, Bill>> billsForYear(String year) =>
      filterBills(year: year);

  List<MapEntry<dynamic, Bill>> billsForMonth(String month) =>
      filterBills(month: month);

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

    final paidList = list.where((e) => e.value.isPaid).toList();
    final unpaidList = list.where((e) => !e.value.isPaid).toList();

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

  // Income analytics distinguish billed amounts from money actually collected.
  Map<String, dynamic> computeDualIncomeAnalytics(
      List<MapEntry<dynamic, Bill>> list) {
    final varisankhya = list
        .where((e) => e.value.incomeType == IncomeType.varisankhya)
        .toList();
    final donation =
        list.where((e) => e.value.incomeType == IncomeType.donation).toList();

    final varBilled = varisankhya.fold(0.0, (sum, e) => sum + e.value.amount);
    final donBilled = donation.fold(0.0, (sum, e) => sum + e.value.amount);
    final varCollected = varisankhya
        .where((e) => e.value.isPaid)
        .fold(0.0, (sum, e) => sum + e.value.amount);
    final donCollected = donation
        .where((e) => e.value.isPaid)
        .fold(0.0, (sum, e) => sum + e.value.amount);
    final totalBilled = varBilled + donBilled;
    final totalCollected = varCollected + donCollected;

    return {
      'var': varCollected,
      'don': donCollected,
      'combined': totalCollected,
      'varBilled': varBilled,
      'donBilled': donBilled,
      'totalBilled': totalBilled,
      'outstanding': totalBilled - totalCollected,
      'varCount': varisankhya.length,
      'donCount': donation.length,
      'totalCount': list.length,
    };
  }

  // Unchanged yearly analytics (PDF relies on structure)
  Map<String, dynamic> computeYearlyIncomeAnalytics(
      List<MapEntry<dynamic, Bill>> list) {
    final varBills = list
        .where((e) => e.value.incomeType == IncomeType.varisankhya)
        .toList();
    final donBills =
        list.where((e) => e.value.incomeType == IncomeType.donation).toList();

    final varBilled = varBills.fold(0.0, (s, e) => s + e.value.amount);
    final donBilled = donBills.fold(0.0, (s, e) => s + e.value.amount);
    final varIncome = varBills
        .where((e) => e.value.isPaid)
        .fold(0.0, (s, e) => s + e.value.amount);
    final donIncome = donBills
        .where((e) => e.value.isPaid)
        .fold(0.0, (s, e) => s + e.value.amount);

    final paidList = list.where((e) => e.value.isPaid).toList();
    final unpaidList = list.where((e) => !e.value.isPaid).toList();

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
      "varBilled": varBilled,
      "donBilled": donBilled,
      "totalBilled": varBilled + donBilled,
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
