import 'package:hive/hive.dart';

part 'expense.g.dart';

@HiveType(typeId: 3)
class Expense {
  @HiveField(0)
  String chrNo;

  @HiveField(1)
  DateTime date;

  @HiveField(2)
  String particulars;

  @HiveField(3)
  String details;

  @HiveField(4)
  double amount;

  Expense({
    required this.chrNo,
    required this.date,
    required this.particulars,
    required this.details,
    required this.amount,
  });
}
