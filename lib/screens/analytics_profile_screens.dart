import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/edit_sheets.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final weeklyTotal =
        state.weeklySpending.fold(0.0, (s, e) => s + e.$2);
    final saved = state.monthIncome - state.monthExpense;

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Analytics',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.trending_down,
                  color: AppColors.coral,
                  label: 'Spent (7 days)',
                  value: formatRs(weeklyTotal),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  icon: Icons.savings,
                  color: AppColors.teal,
                  label: saved >= 0 ? 'Saved this month' : 'Overspent',
                  value: formatRs(saved.abs()),
                ),
              ),
            ],
          ),
          const SectionHeader(title: 'Spending — last 7 days'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: WeeklyBarChart(data: state.weeklySpending),
            ),
          ),
          const SectionHeader(title: 'Income vs expense (this month)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _CompareRow(
                      label: 'Income',
                      amount: state.monthIncome,
                      maxAmount: state.monthIncome > state.monthExpense
                          ? state.monthIncome
                          : state.monthExpense,
                      color: AppColors.teal),
                  const SizedBox(height: 14),
                  _CompareRow(
                      label: 'Expense',
                      amount: state.monthExpense,
                      maxAmount: state.monthIncome > state.monthExpense
                          ? state.monthIncome
                          : state.monthExpense,
                      color: AppColors.coral),
                ],
              ),
            ),
          ),
          const SectionHeader(title: 'Where the money went'),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: CategoryBreakdown(data: state.categoryBreakdown),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _StatCard(
      {required this.icon,
      required this.color,
      required this.label,
      required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 12),
            Text(value,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  final String label;
  final double amount;
  final double maxAmount;
  final Color color;
  const _CompareRow(
      {required this.label,
      required this.amount,
      required this.maxAmount,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(formatRs(amount),
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: maxAmount == 0 ? 0 : amount / maxAmount,
            minHeight: 12,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final user = state.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      children: [
        Text('Profile',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                child: Text(
                  (user?.firstName ?? 'S').substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.name ?? 'Student',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    Text(user?.email ?? '',
                        style: const TextStyle(color: Colors.white70)),
                    if ((user?.university ?? '').isNotEmpty)
                      Text(user!.university,
                          style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                onPressed: () => showEditProfileSheet(context),
              ),
            ],
          ),
        ),
        const SectionHeader(title: 'My money'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Display name'),
                subtitle: Text(user?.name ?? 'Student'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => showEditProfileSheet(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading:
                    const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('Monthly budget'),
                subtitle: Text(
                    '${formatRs(state.budget)} • ${formatRs(state.monthExpense)} spent this month'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => showEditBudgetSheet(context),
              ),
            ],
          ),
        ),
        const SectionHeader(title: 'Account'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Email'),
            subtitle: Text(user?.email ?? ''),
          ),
        ),
        const SectionHeader(title: 'Settings'),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Dark mode'),
            value: isDark,
            onChanged: state.setDarkMode,
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => state.logout(),
          icon: const Icon(Icons.logout, color: AppColors.coral),
          label: const Text('Sign out',
              style: TextStyle(color: AppColors.coral)),
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 16),
        Text('PocketCampus',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text('Version 2.1.0',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12)),
      ],
    );
  }
}
