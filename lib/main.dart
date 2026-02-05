import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/customer.dart';
import 'models/bill.dart';
import 'models/expense.dart';
import 'screens/dashboard.dart';
import 'services/db_service.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive once
  await Hive.initFlutter();

  // Register adapters once
  Hive.registerAdapter(CustomerAdapter());
  Hive.registerAdapter(BillAdapter());
  Hive.registerAdapter(ExpenseAdapter());

  // Open boxes once
  await Hive.openBox<Customer>('customers');
  await Hive.openBox<Bill>('bills');
  await Hive.openBox<Expense>('expenses');

  // 🚀 Migration - Fix missing incomeType
  final billsBox = Hive.box<Bill>('bills');

  for (var key in billsBox.keys) {
    final bill = billsBox.get(key);
    if (bill != null) {
      final raw = bill.incomeType;
      if (!(raw is String) || raw.trim().isEmpty) {
        bill.incomeType = "Varisankhya";
        await billsBox.put(key, bill);
      }
    }
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Provider<DbService>(
      create: (_) => DbService(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Billing App',
        theme: ThemeData(
          primarySwatch: Colors.green,
        ),
        home: DashboardScreen(),
      ),
    );
  }
}
