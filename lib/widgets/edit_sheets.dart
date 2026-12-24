import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Shared edit sheets: monthly budget + profile (name/university/budget).
/// Used from Dashboard (tap budget card / Edit) and Profile.

void _showSaved(BuildContext context, bool ok, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(ok ? message : 'Could not save — try again')),
  );
}

/// Edit monthly budget only. Prefilled with the current budget.
void showEditBudgetSheet(BuildContext context) {
  final state = AppStateScope.of(context);
  final controller =
      TextEditingController(text: state.budget.round().toString());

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
          const Text('Monthly budget',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            'This is the amount you plan to spend each month.',
            style: TextStyle(
                color: Theme.of(sheetContext).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Budget per month (Rs.)',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              helperText: 'e.g. 25000, 30000, 50000',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () async {
              final value =
                  double.tryParse(controller.text.replaceAll(',', ''));
              if (value == null || value <= 0) {
                ScaffoldMessenger.of(sheetContext).showSnackBar(
                    const SnackBar(
                        content: Text('Enter a budget above Rs. 0')));
                return;
              }
              final ok = await state.updateProfile(monthlyBudget: value);
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              _showSaved(context, ok, 'Budget updated to ${formatRs(value)}');
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save budget'),
          ),
        ],
      ),
    ),
  );
}

/// Edit display name, university and monthly budget together.
void showEditProfileSheet(BuildContext context) {
  final state = AppStateScope.of(context);
  final user = state.user;
  final name = TextEditingController(text: user?.name ?? '');
  final university = TextEditingController(text: user?.university ?? '');
  final budget =
      TextEditingController(text: state.budget.round().toString());

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit profile',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              decoration: const InputDecoration(
                labelText: 'Display name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: university,
              decoration: const InputDecoration(
                labelText: 'University',
                prefixIcon: Icon(Icons.school_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: budget,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Monthly budget (Rs.)',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                final value =
                    double.tryParse(budget.text.replaceAll(',', ''));
                if (name.text.trim().isEmpty) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(content: Text('Name cannot be empty')));
                  return;
                }
                if (value == null || value <= 0) {
                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                      const SnackBar(
                          content: Text('Enter a budget above Rs. 0')));
                  return;
                }
                final ok = await state.updateProfile(
                  name: name.text.trim(),
                  university: university.text.trim(),
                  monthlyBudget: value,
                );
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                _showSaved(context, ok, 'Profile updated');
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save profile'),
            ),
          ],
        ),
      ),
    ),
  );
}
