import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/edit_sheets.dart';
import 'money_screen.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onSeeMoney;
  final VoidCallback onSeeStudy;
  const DashboardScreen(
      {super.key, required this.onSeeMoney, required this.onSeeStudy});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final user = state.user;
    final goal = state.goals.isEmpty ? null : state.goals.first;

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Assalam-o-Alaikum,',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    Text(user?.firstName ?? 'Student',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Hero balance card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.teal.withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_balance_wallet,
                        color: Colors.white70, size: 18),
                    SizedBox(width: 8),
                    Text('Current balance',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: state.balance),
                  duration: const Duration(milliseconds: 700),
                  builder: (context, value, _) => Text(
                    formatRs(value),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _HeroStat(
                        icon: Icons.arrow_downward,
                        label: 'Income this month',
                        value: formatRs(state.monthIncome),
                      ),
                    ),
                    Expanded(
                      child: _HeroStat(
                        icon: Icons.arrow_upward,
                        label: 'Spent this month',
                        value: formatRs(state.monthExpense),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Budget progress (tap card or Edit to change your budget)
          SectionHeader(
            title: 'Monthly budget',
            actionLabel: 'Edit',
            onAction: () => showEditBudgetSheet(context),
          ),
          Card(
            child: InkWell(
              onTap: () => showEditBudgetSheet(context),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${formatRs(state.monthExpense)} of ${formatRs(state.budget)}'),
                      ),
                      Text('${(state.budgetProgress * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: state.budgetProgress,
                      minHeight: 12,
                      backgroundColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation(
                        state.budgetProgress > 0.85
                            ? AppColors.coral
                            : AppColors.teal,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    state.budgetProgress > 0.85
                        ? 'You are close to your monthly budget.'
                        : 'You have ${formatRs(state.budget - state.monthExpense)} left this month.',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 15, color: Colors.grey),
                      SizedBox(width: 4),
                      Text('Tap to edit your monthly budget',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
              ),
            ),
          ),

          // Today's study
          SectionHeader(
              title: "Today's study",
              actionLabel: 'Open planner',
              onAction: onSeeStudy),
          if (state.todayTasks.isEmpty)
            const Card(
              child: EmptyState(
                icon: Icons.check_circle_outline,
                title: 'All clear for today',
                subtitle: 'Nothing due today. Plan ahead in the Study tab.',
              ),
            )
          else
            Card(
              child: Column(
                children: state.todayTasks
                    .map((task) => CheckboxListTile(
                          value: task.completed,
                          onChanged: (_) => state.toggleTask(task),
                          title: Text(task.title),
                          subtitle: Text(
                              '${task.subject} • ${task.priority.name} priority'),
                          controlAffinity: ListTileControlAffinity.leading,
                        ))
                    .toList(),
              ),
            ),

          // Savings highlight
          if (goal != null) ...[
            SectionHeader(
                title: 'Savings goal',
                actionLabel: 'See all',
                onAction: onSeeMoney),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    ProgressRing(
                      progress: goal.progress,
                      centerText: '${(goal.progress * 100).round()}%',
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${goal.emoji} ${goal.title}',
                              style: const TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                              '${formatRs(goal.savedAmount)} saved of ${formatRs(goal.targetAmount)}'),
                          const SizedBox(height: 4),
                          Text(
                            '${formatRs(goal.targetAmount - goal.savedAmount)} to go',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Recent transactions
          SectionHeader(
              title: 'Recent transactions',
              actionLabel: 'See all',
              onAction: onSeeMoney),
          if (state.transactions.isEmpty)
            Card(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No transactions yet',
                subtitle: 'Add your first income or expense to '
                    'start tracking your money.',
                actionLabel: 'Add transaction',
                onAction: () => showAddTransactionSheet(context),
              ),
            )
          else
            Card(
              child: Column(
                children: state.transactions
                    .take(5)
                    .map((tx) => TransactionTile(
                          tx: tx,
                          onTap: () =>
                              showAddTransactionSheet(context, existing: tx),
                        ))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _HeroStat(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  style:
                      const TextStyle(color: Colors.white70, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
