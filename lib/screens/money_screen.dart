import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Money tab: Transactions | Savings Goals.
class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  int _tab = 0; // 0 transactions, 1 goals
  String _query = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Money',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.receipt_long),
                  label: Text('Transactions')),
              ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.savings),
                  label: Text('Goals')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
        Expanded(
          child: _tab == 0
              ? _TransactionsTab(
                  query: _query,
                  filter: _filter,
                  onQuery: (v) => setState(() => _query = v),
                  onFilter: (v) => setState(() => _filter = v),
                )
              : const _GoalsTab(),
        ),
      ],
    );
  }
}

class _TransactionsTab extends StatelessWidget {
  final String query;
  final String filter;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onFilter;
  const _TransactionsTab(
      {required this.query,
      required this.filter,
      required this.onQuery,
      required this.onFilter});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final filters = [
      'All',
      ...expenseCategories.map((c) => c.name),
      ...incomeCategories.map((c) => c.name),
    ].toSet().toList();

    final visible = state.transactions.where((tx) {
      final matchesFilter = filter == 'All' || tx.category == filter;
      final q = query.toLowerCase();
      final matchesQuery = q.isEmpty ||
          tx.note.toLowerCase().contains(q) ||
          tx.category.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          TextField(
            onChanged: onQuery,
            decoration: const InputDecoration(
              hintText: 'Search biryani, hostel, freelance…',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filters
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: filter == f,
                          onSelected: (_) => onFilter(f),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const EmptyState(
              icon: Icons.search_off,
              title: 'Nothing found',
              subtitle: 'Try another search, or tap + to add a transaction.',
            )
          else
            Card(
              child: Column(
                children: visible
                    .map((tx) => Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: AppColors.coral,
                            child:
                                const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) {
                            state.deleteTransaction(tx.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Transaction deleted')));
                          },
                          child: TransactionTile(
                            tx: tx,
                            onTap: () => showAddTransactionSheet(context,
                                existing: tx),
                          ),
                        ))
                    .toList(),
              ),
            ),
          const SizedBox(height: 8),
          const Text('Tip: tap ✏️ to edit • swipe left to delete.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        FilledButton.icon(
          onPressed: () => showAddGoalSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('New savings goal'),
        ),
        const SizedBox(height: 16),
        if (state.goals.isEmpty)
          EmptyState(
            icon: Icons.savings_outlined,
            title: 'No goals yet',
            subtitle: 'A laptop, books, a trip home — set a goal '
                'and watch it grow.',
            actionLabel: 'Create a goal',
            onAction: () => showAddGoalSheet(context),
          )
        else
          ...state.goals.map((goal) => Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      ProgressRing(
                        progress: goal.progress,
                        centerText: '${(goal.progress * 100).round()}%',
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${goal.emoji} ${goal.title}',
                                style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                                '${formatRs(goal.savedAmount)} / ${formatRs(goal.targetAmount)}'),
                            if (goal.deadline != null)
                              Text('By ${formatDate(goal.deadline!)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 10),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _showAddMoney(context, goal),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Add money'),
                                ),
                                IconButton(
                                  tooltip: 'Edit goal',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => showAddGoalSheet(context,
                                      existing: goal),
                                ),
                                IconButton(
                                  tooltip: 'Delete goal',
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => state.deleteGoal(goal.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  void _showAddMoney(BuildContext context, SavingsGoal goal) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add money to "${goal.title}"',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                  labelText: 'Amount (Rs.)', prefixIcon: Icon(Icons.payments)),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(controller.text) ?? 0;
                if (amount > 0) {
                  AppStateScope.of(context).addToGoal(goal, amount);
                }
                Navigator.of(sheetContext).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create a goal, or edit one when [existing] is given (prefilled).
void showAddGoalSheet(BuildContext context, {SavingsGoal? existing}) {
  final title = TextEditingController(text: existing?.title ?? '');
  final target = TextEditingController(
      text: existing == null ? '' : existing.targetAmount.round().toString());
  final saved = TextEditingController(
      text: existing == null ? '0' : existing.savedAmount.round().toString());
  var emoji = existing?.emoji ?? '🎯';
  const emojis = ['🎯', '💻', '📚', '🏔️', '📱', '🏍️', '✈️', '🎓'];

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(existing == null ? 'New savings goal' : 'Edit savings goal',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: emojis
                  .map((e) => ChoiceChip(
                        label: Text(e, style: const TextStyle(fontSize: 18)),
                        selected: emoji == e,
                        onSelected: (_) => setSheetState(() => emoji = e),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
            TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Goal title')),
            const SizedBox(height: 12),
            TextField(
                controller: target,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Target amount (Rs.)')),
            const SizedBox(height: 12),
            TextField(
                controller: saved,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Already saved (Rs.)',
                    helperText: 'How much you have saved so far')),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                final amount =
                    double.tryParse(target.text.replaceAll(',', '')) ?? 0;
                final savedAmount =
                    double.tryParse(saved.text.replaceAll(',', '')) ?? -1;
                if (title.text.trim().isEmpty ||
                    amount <= 0 ||
                    savedAmount < 0) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Enter a title, target above 0 and saved 0 or more')));
                  return;
                }
                final state = AppStateScope.of(context);
                if (existing == null) {
                  state.addGoal(state.buildGoal(
                      title: title.text.trim(),
                      target: amount,
                      emoji: emoji,
                      saved: savedAmount));
                } else {
                  state.updateGoal(existing.copyWith(
                      title: title.text.trim(),
                      targetAmount: amount,
                      savedAmount: savedAmount,
                      emoji: emoji));
                }
                Navigator.of(sheetContext).pop();
              },
              child: Text(existing == null ? 'Create goal' : 'Save changes'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Add Transaction sheet (centre + button), or edit when [existing]
/// is given — every field is prefilled and saved back to the same id.
void showAddTransactionSheet(BuildContext context,
    {MoneyTransaction? existing}) {
  var type = existing?.type ?? TxType.expense;
  var category = existing?.category ?? 'Food';
  var date = existing?.date ?? DateTime.now();
  final amount = TextEditingController(
      text: existing == null ? '' : existing.amount.round().toString());
  final note = TextEditingController(text: existing?.note ?? '');

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final categories =
            type == TxType.expense ? expenseCategories : incomeCategories;
        if (!categories.any((c) => c.name == category)) {
          category = categories.first.name;
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(
              24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    existing == null
                        ? 'Add transaction'
                        : 'Edit transaction',
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                SegmentedButton<TxType>(
                  segments: const [
                    ButtonSegment(
                        value: TxType.expense,
                        icon: Icon(Icons.arrow_upward),
                        label: Text('Expense')),
                    ButtonSegment(
                        value: TxType.income,
                        icon: Icon(Icons.arrow_downward),
                        label: Text('Income')),
                  ],
                  selected: {type},
                  onSelectionChanged: (s) =>
                      setSheetState(() => type = s.first),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                      labelText: 'Amount (Rs.)',
                      prefixIcon: Icon(Icons.payments)),
                ),
                const SizedBox(height: 16),
                const Text('Category',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories
                      .map((c) => ChoiceChip(
                            avatar: Icon(c.icon, size: 16, color: c.color),
                            label: Text(c.name),
                            selected: category == c.name,
                            onSelected: (_) =>
                                setSheetState(() => category = c.name),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: note,
                  decoration: const InputDecoration(
                      labelText: 'Note (e.g. Biryani with friends)',
                      prefixIcon: Icon(Icons.notes)),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: Text(formatDate(date)),
                  trailing: const Text('Change'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date.isAfter(DateTime.now())
                          ? DateTime.now()
                          : date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setSheetState(() => date = picked);
                  },
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    final value =
                        double.tryParse(amount.text.replaceAll(',', '')) ?? 0;
                    if (value <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Enter an amount above 0')));
                      return;
                    }
                    final state = AppStateScope.of(context);
                    if (existing == null) {
                      state.addTransaction(state.buildTransaction(
                        type: type,
                        amount: value,
                        category: category,
                        note: note.text.trim(),
                        date: date,
                      ));
                    } else {
                      state.updateTransaction(existing.copyWith(
                        type: type,
                        amount: value,
                        category: category,
                        note: note.text.trim(),
                        date: date,
                      ));
                    }
                    Navigator.of(sheetContext).pop();
                  },
                  child: Text(existing == null
                      ? 'Save transaction'
                      : 'Save changes'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
