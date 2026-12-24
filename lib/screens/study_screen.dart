import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Study tab: planner tasks + Pomodoro focus timer.
class StudyScreen extends StatefulWidget {
  const StudyScreen({super.key});

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final done = state.tasks.where((t) => t.completed).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text('Study',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ),
              Chip(label: Text('$done/${state.tasks.length} done')),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.checklist),
                  label: Text('Planner')),
              ButtonSegment(
                  value: 1, icon: Icon(Icons.timer), label: Text('Focus')),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
        Expanded(child: _tab == 0 ? const _PlannerTab() : const _FocusTab()),
      ],
    );
  }
}

class _PlannerTab extends StatelessWidget {
  const _PlannerTab();

  Color _priorityColor(Priority p) => switch (p) {
        Priority.high => AppColors.coral,
        Priority.medium => AppColors.amber,
        Priority.low => AppColors.teal,
      };

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final sorted = [...state.tasks]..sort((a, b) {
        if (a.completed != b.completed) return a.completed ? 1 : -1;
        return a.dueDate.compareTo(b.dueDate);
      });

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          FilledButton.icon(
            onPressed: () => showAddTaskSheet(context),
            icon: const Icon(Icons.add),
            label: const Text('Add study task'),
          ),
          const SizedBox(height: 16),
          if (sorted.isEmpty)
            EmptyState(
              icon: Icons.menu_book_outlined,
              title: 'No study tasks',
              subtitle: 'Add assignments, lectures and revision '
                  'sessions to plan your week.',
              actionLabel: 'Add a task',
              onAction: () => showAddTaskSheet(context),
            )
          else
            ...sorted.map((task) {
              final overdue = !task.completed &&
                  task.dueDate.isBefore(DateTime.now()) &&
                  !isSameDay(task.dueDate, DateTime.now());
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Checkbox(
                    value: task.completed,
                    onChanged: (_) => state.toggleTask(task),
                  ),
                  title: Text(
                    task.title,
                    style: TextStyle(
                      decoration:
                          task.completed ? TextDecoration.lineThrough : null,
                      color: task.completed ? Colors.grey : null,
                    ),
                  ),
                  subtitle: Text(
                    '${task.subject} • ${isSameDay(task.dueDate, DateTime.now()) ? 'Today' : formatDate(task.dueDate)}'
                    '${overdue ? ' • Overdue!' : ''}',
                    style: TextStyle(color: overdue ? AppColors.coral : null),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _priorityColor(task.priority)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(task.priority.name,
                            style: TextStyle(
                                color: _priorityColor(task.priority),
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ),
                      IconButton(
                        tooltip: 'Edit task',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            showAddTaskSheet(context, existing: task),
                      ),
                      IconButton(
                        tooltip: 'Delete task',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => state.deleteTask(task.id),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Add a study task, or edit one when [existing] is given (prefilled).
void showAddTaskSheet(BuildContext context, {StudyTask? existing}) {
  final title = TextEditingController(text: existing?.title ?? '');
  final subject = TextEditingController(text: existing?.subject ?? '');
  var priority = existing?.priority ?? Priority.medium;
  var due = existing?.dueDate ?? DateTime.now();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(existing == null ? 'Add study task' : 'Edit study task',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              TextField(
                  controller: title,
                  autofocus: true,
                  decoration: const InputDecoration(
                      labelText: 'Task (e.g. Revise chapter 4)')),
              const SizedBox(height: 12),
              TextField(
                  controller: subject,
                  decoration: const InputDecoration(
                      labelText: 'Subject (e.g. Database Systems)')),
              const SizedBox(height: 16),
              const Text('Priority',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: Priority.values
                    .map((p) => ChoiceChip(
                          label: Text(p.name),
                          selected: priority == p,
                          onSelected: (_) =>
                              setSheetState(() => priority = p),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today),
                title: Text('Due: ${formatDate(due)}'),
                trailing: const Text('Change'),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: due,
                    firstDate: DateTime.now()
                        .subtract(const Duration(days: 30)),
                    lastDate:
                        DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setSheetState(() => due = picked);
                },
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  if (title.text.trim().isEmpty) {
                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                        const SnackBar(
                            content: Text('Enter a task title')));
                    return;
                  }
                  final state = AppStateScope.of(context);
                  final subjectText = subject.text.trim().isEmpty
                      ? 'General'
                      : subject.text.trim();
                  if (existing == null) {
                    state.addTask(state.buildTask(
                      title: title.text.trim(),
                      subject: subjectText,
                      priority: priority,
                      dueDate: due,
                    ));
                  } else {
                    state.updateTask(existing.copyWith(
                      title: title.text.trim(),
                      subject: subjectText,
                      priority: priority,
                      dueDate: due,
                    ));
                  }
                  Navigator.of(sheetContext).pop();
                },
                child:
                    Text(existing == null ? 'Add task' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Pomodoro: 25 min focus / 5 min break, circular progress.
class _FocusTab extends StatefulWidget {
  const _FocusTab();

  @override
  State<_FocusTab> createState() => _FocusTabState();
}

class _FocusTabState extends State<_FocusTab> {
  static const _focusSeconds = 25 * 60;
  static const _breakSeconds = 5 * 60;

  int _remaining = _focusSeconds;
  bool _running = false;
  bool _isBreak = false;
  int _sessionsDone = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _total => _isBreak ? _breakSeconds : _focusSeconds;
  double get _progress => 1 - (_remaining / _total);
  String get _label {
    final m = (_remaining ~/ 60).toString().padLeft(2, '0');
    final s = (_remaining % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _timer?.cancel();
        setState(() {
          _running = false;
          if (!_isBreak) _sessionsDone++;
          _isBreak = !_isBreak;
          _remaining = _total;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_isBreak
              ? 'Focus session complete. Take a short break.'
              : 'Break over — back to focus 💪'),
        ));
      } else {
        setState(() => _remaining--);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _isBreak = false;
      _remaining = _focusSeconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
      children: [
        Text(_isBreak ? 'Break' : 'Focus',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text('Sessions completed: $_sessionsDone',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 260,
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 260,
                  height: 260,
                  child: CircularProgressIndicator(
                    value: _progress,
                    strokeWidth: 14,
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation(
                        _isBreak ? AppColors.amber : AppColors.teal),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_label,
                        style: const TextStyle(
                            fontSize: 52, fontWeight: FontWeight.w800)),
                    Text(_running ? 'Stay focused…' : 'Ready when you are'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 36),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _reset,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset'),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(130, 52)),
            ),
            const SizedBox(width: 16),
            FilledButton.icon(
              onPressed: _toggle,
              icon: Icon(_running ? Icons.pause : Icons.play_arrow),
              label: Text(_running ? 'Pause' : 'Start'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(150, 52)),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Pomodoro technique: study in 25-minute sprints with 5-minute breaks. '
              'Phone on silent, one subject at a time — your future self says thanks.',
            ),
          ),
        ),
      ],
    );
  }
}
