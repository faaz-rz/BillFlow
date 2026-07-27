import 'dart:io';

import 'package:billing/models/bill.dart';
import 'package:billing/models/customer.dart';
import 'package:billing/models/expense.dart';
import 'package:billing/services/db_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory testDirectory;
  late Box<Customer> customers;
  late Box<Bill> bills;
  late Box<Expense> expenses;
  late DbService db;

  setUpAll(() async {
    testDirectory = await Directory.systemTemp.createTemp('billflow_test_');
    Hive.init(testDirectory.path);

    Hive.registerAdapter(CustomerAdapter());
    Hive.registerAdapter(BillAdapter());
    Hive.registerAdapter(ExpenseAdapter());

    customers = await Hive.openBox<Customer>('test_customers');
    bills = await Hive.openBox<Bill>('test_bills');
    expenses = await Hive.openBox<Expense>('test_expenses');
  });

  setUp(() async {
    await customers.clear();
    await bills.clear();
    await expenses.clear();
    db = DbService(
      customersBox: customers,
      billsBox: bills,
      expensesBox: expenses,
    );
  });

  tearDownAll(() async {
    await Hive.close();
    if (await testDirectory.exists()) {
      await testDirectory.delete(recursive: true);
    }
  });

  test('customer deletion also removes only that customer bills', () async {
    final firstCustomer = await db.addCustomer(
      Customer(name: 'Amina', phone: '1111111', address: 'North Street'),
    );
    final secondCustomer = await db.addCustomer(
      Customer(name: 'Ravi', phone: '2222222', address: 'South Street'),
    );

    await db.addBill(_bill(customerId: firstCustomer.toString(), amount: 250));
    await db.addBill(_bill(customerId: secondCustomer.toString(), amount: 500));

    await db.deleteCustomer(firstCustomer);

    expect(db.getCustomerByKey(firstCustomer), isNull);
    expect(db.getCustomerByKey(secondCustomer), isNotNull);
    expect(db.allBillsList(), hasLength(1));
    expect(db.allBillsList().single.value.customerId, '$secondCustomer');
  });

  test('duplicate phone detection can exclude the customer being edited',
      () async {
    final customerKey = await db.addCustomer(
      Customer(name: 'Amina', phone: '1111111', address: 'North Street'),
    );

    expect(db.customerPhoneExists('1111111'), isTrue);
    expect(
      db.customerPhoneExists('1111111', excludingKey: customerKey),
      isFalse,
    );
  });

  test('bill analytics separate collected and outstanding amounts', () async {
    await db.addBill(
      _bill(
        amount: 300,
        status: BillStatus.paid,
        incomeType: IncomeType.varisankhya,
      ),
    );
    await db.addBill(
      _bill(
        amount: 200,
        status: BillStatus.unpaid,
        incomeType: IncomeType.donation,
      ),
    );

    final entries = db.allBillsList();
    final billing = db.computeAnalytics(entries);
    final income = db.computeDualIncomeAnalytics(entries);

    expect(billing['paidAmount'], 300);
    expect(billing['unpaidAmount'], 200);
    expect(billing['collectionRate'], 60);
    expect(income['totalBilled'], 500);
    expect(income['combined'], 300);
    expect(income['outstanding'], 200);
  });

  test('togglePaid records and clears the payment timestamp', () async {
    final key = await db.addBill(_bill(amount: 100));

    await db.togglePaid(key);
    expect(bills.get(key)!.status, BillStatus.paid);
    expect(bills.get(key)!.paidAt, isNotNull);

    await db.togglePaid(key);
    expect(bills.get(key)!.status, BillStatus.unpaid);
    expect(bills.get(key)!.paidAt, isNull);
  });

  test('filters bills without losing customer, month, or year constraints',
      () async {
    await db.addBill(
      _bill(customerId: '1', month: '2026-07', amount: 100),
    );
    await db.addBill(
      _bill(customerId: '2', month: '2026-07', amount: 200),
    );
    await db.addBill(
      _bill(customerId: '1', month: '2025-07', amount: 300),
    );

    expect(
      db.filterBills(year: '2026', month: '2026-07', customerKey: 1),
      hasLength(1),
    );
    expect(db.billsForYear('2026'), hasLength(2));
    expect(db.billsForMonth('2026-07'), hasLength(2));
  });

  test('expense totals and period filters are calculated correctly', () async {
    await db.addExpense(
      Expense(
        chrNo: 'CHR-1',
        date: DateTime(2026, 7, 4),
        particulars: 'Food',
        details: 'Community event',
        amount: 125.50,
      ),
    );
    await db.addExpense(
      Expense(
        chrNo: 'CHR-2',
        date: DateTime(2026, 8, 1),
        particulars: 'Travel',
        details: 'Local travel',
        amount: 74.50,
      ),
    );

    expect(db.expensesForMonth('2026-07'), hasLength(1));
    expect(db.expensesForYear('2026'), hasLength(2));
    expect(db.totalExpense(db.allExpenses()), 200);
  });
}

Bill _bill({
  String customerId = '1',
  String month = '2026-07',
  double amount = 100,
  String status = BillStatus.unpaid,
  String incomeType = IncomeType.varisankhya,
}) {
  return Bill(
    customerId: customerId,
    customerName: 'Test Customer',
    phone: '9999999',
    month: month,
    amount: amount,
    status: status,
    incomeType: incomeType,
    createdAt: DateTime(2026, 7, 1),
    paidAt: status == BillStatus.paid ? DateTime(2026, 7, 2) : null,
  );
}
