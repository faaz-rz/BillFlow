import 'package:hive/hive.dart';

part 'bill.g.dart'; // <-- required for auto-generated adapter

abstract final class BillStatus {
  static const paid = 'paid';
  static const unpaid = 'unpaid';
}

abstract final class IncomeType {
  static const varisankhya = 'Varisankhya';
  static const donation = 'Donation';

  static const values = [varisankhya, donation];
}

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

  @HiveField(8, defaultValue: IncomeType.varisankhya)
  String incomeType; // donation / varisankhya

  Bill({
    required this.customerId,
    required this.customerName,
    required this.phone,
    required this.month,
    required this.amount,
    required this.incomeType,
    this.status = BillStatus.unpaid,
    DateTime? createdAt,
    this.paidAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isPaid => status == BillStatus.paid;

  Bill copyWith({
    String? customerId,
    String? customerName,
    String? phone,
    String? month,
    double? amount,
    String? status,
    DateTime? createdAt,
    DateTime? paidAt,
    bool clearPaidAt = false,
    String? incomeType,
  }) {
    return Bill(
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      month: month ?? this.month,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      paidAt: clearPaidAt ? null : paidAt ?? this.paidAt,
      incomeType: incomeType ?? this.incomeType,
    );
  }
}
