import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

/// PocketCampus logo mark: a wallet with a graduation cap, drawn from
/// Material icons so it stays crisp at every size.
class LogoMark extends StatelessWidget {
  final double size;
  final bool onDark;
  const LogoMark({super.key, this.size = 44, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: onDark ? null : AppColors.heroGradient,
        color: onDark ? Colors.white.withValues(alpha: 0.16) : null,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.account_balance_wallet_outlined,
              size: size * 0.52, color: Colors.white),
          Positioned(
            top: size * 0.13,
            right: size * 0.13,
            child: Container(
              width: size * 0.3,
              height: size * 0.3,
              decoration: const BoxDecoration(
                color: Color(0xFFF2B544),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.school,
                  size: size * 0.19, color: AppColors.tealDeep),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(
      {super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      this.actionLabel,
      this.onAction});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 34,
            backgroundColor: scheme.primaryContainer,
            child: Icon(icon, size: 32, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final MoneyTransaction tx;

  /// When set, tapping the tile (or its pencil icon) edits the transaction.
  final VoidCallback? onTap;
  const TransactionTile({super.key, required this.tx, this.onTap});

  @override
  Widget build(BuildContext context) {
    final info = categoryInfo(tx.category);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: info.color.withValues(alpha: 0.15),
        child: Icon(info.icon, color: info.color, size: 20),
      ),
      title: Text(tx.note.isEmpty ? tx.category : tx.note,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${tx.category} • ${formatDate(tx.date)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${tx.isIncome ? '+' : '-'} ${formatRs(tx.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: tx.isIncome ? AppColors.teal : AppColors.coral,
            ),
          ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
            ),
        ],
      ),
    );
  }
}

/// Circular progress ring drawn with CustomPainter (no chart package).
class ProgressRing extends StatelessWidget {
  final double progress; // 0..1
  final double size;
  final String centerText;
  const ProgressRing(
      {super.key,
      required this.progress,
      this.size = 76,
      required this.centerText});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              trackColor: scheme.surfaceContainerHighest,
              valueColor: AppColors.teal,
            ),
          ),
          Text(centerText,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color valueColor;
  _RingPainter(
      {required this.progress,
      required this.trackColor,
      required this.valueColor});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final value = Paint()
      ..color = valueColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progress, false, value);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

/// Animated weekly bar chart built from plain widgets.
class WeeklyBarChart extends StatelessWidget {
  final List<(String, double)> data;
  const WeeklyBarChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final maxValue =
        data.fold(0.0, (m, e) => math.max(m, e.$2));
    return SizedBox(
      height: 180,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((entry) {
          final fraction = maxValue == 0 ? 0.0 : entry.$2 / maxValue;
          final isToday = entry == data.last;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(entry.$2 == 0 ? '' : formatRs(entry.$2, compact: true),
                    style: const TextStyle(fontSize: 10)),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: fraction),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  builder: (context, value, _) => Container(
                    width: 26,
                    height: 8 + value * 110,
                    decoration: BoxDecoration(
                      color: isToday
                          ? AppColors.teal
                          : AppColors.teal.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(entry.$1,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isToday ? FontWeight.w700 : FontWeight.normal)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Category breakdown with proportional bars.
class CategoryBreakdown extends StatelessWidget {
  final List<(String, double)> data;
  const CategoryBreakdown({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const EmptyState(
        icon: Icons.pie_chart_outline,
        title: 'No spending yet',
        subtitle: 'Add an expense and your category breakdown will appear here.',
      );
    }
    final total = data.fold(0.0, (s, e) => s + e.$2);
    return Column(
      children: data.map((entry) {
        final info = categoryInfo(entry.$1);
        final fraction = total == 0 ? 0.0 : entry.$2 / total;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: info.color.withValues(alpha: 0.15),
                child: Icon(info.icon, color: info.color, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(entry.$1)),
                        Text('${(fraction * 100).round()}%  •  ${formatRs(entry.$2)}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 8,
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation(info.color),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
