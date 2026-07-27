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

  if (!Hive.isAdapterRegistered(CustomerAdapter().typeId)) {
    Hive.registerAdapter(CustomerAdapter());
  }
  if (!Hive.isAdapterRegistered(BillAdapter().typeId)) {
    Hive.registerAdapter(BillAdapter());
  }
  if (!Hive.isAdapterRegistered(ExpenseAdapter().typeId)) {
    Hive.registerAdapter(ExpenseAdapter());
  }

  // Open boxes once
  await Hive.openBox<Customer>('customers');
  await Hive.openBox<Bill>('bills');
  await Hive.openBox<Expense>('expenses');

  // Normalize records created before income type was introduced.
  final billsBox = Hive.box<Bill>('bills');

  for (var key in billsBox.keys) {
    final bill = billsBox.get(key);
    if (bill != null && !IncomeType.values.contains(bill.incomeType)) {
      bill.incomeType = IncomeType.varisankhya;
      await billsBox.put(key, bill);
    }
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
        home: const DashboardScreen(),
      ),
    );
  }
}
