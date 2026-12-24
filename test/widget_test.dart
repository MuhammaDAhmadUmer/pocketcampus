import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_campus/models/models.dart';
import 'package:pocket_campus/state/app_state.dart';
import 'package:pocket_campus/theme/app_theme.dart';

void main() {
  test('formatRs formats with commas', () {
    expect(formatRs(12500), 'Rs. 12,500');
    expect(formatRs(850), 'Rs. 850');
    expect(formatRs(-500), '-Rs. 500');
  });

  test('a fresh account state starts empty and computes balance', () {
    final state = AppState();
    expect(state.isLoggedIn, isFalse);
    expect(state.transactions, isEmpty);
    expect(state.tasks, isEmpty);
    expect(state.goals, isEmpty);
    state.transactions = [
      MoneyTransaction(
          id: 'a',
          type: TxType.income,
          amount: 1000,
          category: 'Allowance',
          note: '',
          date: DateTime.now()),
      MoneyTransaction(
          id: 'b',
          type: TxType.expense,
          amount: 250,
          category: 'Food',
          note: '',
          date: DateTime.now()),
    ];
    expect(state.balance, 750);
    expect(state.monthIncome, 1000);
    expect(state.monthExpense, 250);
    expect(state.weeklySpending.length, 7);
  });

  test('Firestore mapping round-trips a transaction', () {
    final date = DateTime(2026, 12, 24, 10, 30);
    final tx = MoneyTransaction(
        id: 'x1',
        type: TxType.expense,
        amount: 499.5,
        category: 'Books',
        note: 'DSA notes',
        date: date);
    final map = tx.toFirestore();
    expect(map['date'], isA<Timestamp>());
    final back = MoneyTransaction.fromFirestore('x1', map);
    expect(back.type, TxType.expense);
    expect(back.amount, 499.5);
    expect(back.category, 'Books');
    expect(back.date, date);
  });

  test('goal progress is clamped', () {
    const goal = SavingsGoal(
        id: '1', title: 'Laptop', targetAmount: 100, savedAmount: 150);
    expect(goal.progress, 1.0);
  });
}
