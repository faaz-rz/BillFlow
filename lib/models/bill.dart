import 'package:hive/hive.dart';

part 'bill.g.dart'; // <-- required for auto-generated adapter

@HiveType(typeId: 1)
class Bill extends HiveObject {
  @HiveField(0)
  String customerId;

  @HiveField(1)
  String customerName;

  @HiveField(2)
  String phone;

  @HiveField(3)
  String month;

  @HiveField(4)
  double amount;

  @HiveField(5)
  String status; // paid/unpaid

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  DateTime? paidAt;

  @HiveField(8)
  String incomeType; // donation / varisankhya

  Bill({
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.month,
    required this.amount,
    required this.incomeType,
    this.status = 'unpaid',
    DateTime? createdAt,
    this.paidAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
