import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Firestore stores dates as Timestamp; tolerate ISO strings too so
/// hand-edited documents never crash the app.
DateTime _dateFrom(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
  return DateTime.now();
}

DateTime? _dateFromOrNull(Object? value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String university;
  final double monthlyBudget;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.university = '',
    this.monthlyBudget = 30000,
  });

  factory AppUser.fromFirestore(String id, Map<String, dynamic> data) =>
      AppUser(
        id: id,
        name: data['name']?.toString() ?? 'Student',
        email: data['email']?.toString() ?? '',
        university: data['university']?.toString() ?? '',
        monthlyBudget: (data['monthlyBudget'] as num?)?.toDouble() ?? 30000,
      );

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'university': university,
        'monthlyBudget': monthlyBudget,
      };

  String get firstName => name.trim().isEmpty ? 'Student' : name.trim().split(' ').first;

  AppUser copyWith({String? name, String? university, double? monthlyBudget}) =>
      AppUser(
        id: id,
        name: name ?? this.name,
        email: email,
        university: university ?? this.university,
        monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      );
}

enum TxType { income, expense }

class MoneyTransaction {
  final String id;
  final TxType type;
  final double amount;
  final String category;
  final String note;
  final DateTime date;

  const MoneyTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.note,
    required this.date,
  });

  bool get isIncome => type == TxType.income;

  MoneyTransaction copyWith({
    TxType? type,
    double? amount,
    String? category,
    String? note,
    DateTime? date,
  }) =>
      MoneyTransaction(
        id: id,
        type: type ?? this.type,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        note: note ?? this.note,
        date: date ?? this.date,
      );

  factory MoneyTransaction.fromFirestore(
          String id, Map<String, dynamic> data) =>
      MoneyTransaction(
        id: id,
        type: data['type'] == 'income' ? TxType.income : TxType.expense,
        amount: (data['amount'] as num?)?.toDouble() ?? 0,
        category: data['category']?.toString() ?? 'Other',
        note: data['note']?.toString() ?? '',
        date: _dateFrom(data['date']),
      );

  Map<String, dynamic> toFirestore() => {
        'type': isIncome ? 'income' : 'expense',
        'amount': amount,
        'category': category,
        'note': note,
        'date': Timestamp.fromDate(date),
      };
}

enum Priority { low, medium, high }

class StudyTask {
  final String id;
  final String title;
  final String subject;
  final Priority priority;
  final DateTime dueDate;
  final bool completed;

  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.priority,
    required this.dueDate,
    this.completed = false,
  });

  StudyTask copyWith({
    String? title,
    String? subject,
    Priority? priority,
    DateTime? dueDate,
    bool? completed,
  }) =>
      StudyTask(
        id: id,
        title: title ?? this.title,
        subject: subject ?? this.subject,
        priority: priority ?? this.priority,
        dueDate: dueDate ?? this.dueDate,
        completed: completed ?? this.completed,
      );

  factory StudyTask.fromFirestore(String id, Map<String, dynamic> data) =>
      StudyTask(
        id: id,
        title: data['title']?.toString() ?? '',
        subject: data['subject']?.toString() ?? 'General',
        priority: Priority.values.firstWhere(
          (p) => p.name == data['priority'],
          orElse: () => Priority.medium,
        ),
        dueDate: _dateFrom(data['dueDate']),
        completed: data['completed'] == true,
      );

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'subject': subject,
        'priority': priority.name,
        'dueDate': Timestamp.fromDate(dueDate),
        'completed': completed,
      };
}

class SavingsGoal {
  final String id;
  final String title;
  final double targetAmount;
  final double savedAmount;
  final String emoji;
  final DateTime? deadline;

  const SavingsGoal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.savedAmount,
    this.emoji = '🎯',
    this.deadline,
  });

  double get progress =>
      targetAmount <= 0 ? 0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  SavingsGoal copyWith({
    String? title,
    double? targetAmount,
    double? savedAmount,
    String? emoji,
    DateTime? deadline,
  }) =>
      SavingsGoal(
        id: id,
        title: title ?? this.title,
        targetAmount: targetAmount ?? this.targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        emoji: emoji ?? this.emoji,
        deadline: deadline ?? this.deadline,
      );

  factory SavingsGoal.fromFirestore(String id, Map<String, dynamic> data) =>
      SavingsGoal(
        id: id,
        title: data['title']?.toString() ?? '',
        targetAmount: (data['targetAmount'] as num?)?.toDouble() ?? 0,
        savedAmount: (data['savedAmount'] as num?)?.toDouble() ?? 0,
        emoji: data['emoji']?.toString() ?? '🎯',
        deadline: _dateFromOrNull(data['deadline']),
      );

  Map<String, dynamic> toFirestore() => {
        'title': title,
        'targetAmount': targetAmount,
        'savedAmount': savedAmount,
        'emoji': emoji,
        'deadline': deadline == null ? null : Timestamp.fromDate(deadline!),
      };
}

/// Category metadata shared by UI + charts.
class CategoryInfo {
  final String name;
  final IconData icon;
  final Color color;
  const CategoryInfo(this.name, this.icon, this.color);
}

const expenseCategories = <CategoryInfo>[
  CategoryInfo('Food', Icons.restaurant, Color(0xFFFF8A5B)),
  CategoryInfo('Transport', Icons.directions_bus, Color(0xFF4EA8DE)),
  CategoryInfo('Hostel', Icons.home, Color(0xFF6C5CE7)),
  CategoryInfo('Books', Icons.menu_book, Color(0xFF0E9F8A)),
  CategoryInfo('Mobile', Icons.phone_android, Color(0xFFF5A623)),
  CategoryInfo('Fun', Icons.sports_esports, Color(0xFFFF6B9D)),
  CategoryInfo('Fees', Icons.school, Color(0xFF5B8C5A)),
  CategoryInfo('Other', Icons.category, Color(0xFF8D99AE)),
];

const incomeCategories = <CategoryInfo>[
  CategoryInfo('Allowance', Icons.account_balance_wallet, Color(0xFF0E9F8A)),
  CategoryInfo('Freelance', Icons.laptop_mac, Color(0xFF6C5CE7)),
  CategoryInfo('Scholarship', Icons.emoji_events, Color(0xFFF5A623)),
  CategoryInfo('Other', Icons.category, Color(0xFF8D99AE)),
];

CategoryInfo categoryInfo(String name) {
  for (final c in [...expenseCategories, ...incomeCategories]) {
    if (c.name == name) return c;
  }
  return expenseCategories.last;
}
