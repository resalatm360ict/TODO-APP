import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/todo_item.dart';

enum FocusMode {
  focus('Focus', 25 * 60),
  shortBreak('Short Break', 5 * 60),
  longBreak('Long Break', 15 * 60);

  const FocusMode(this.label, this.durationSeconds);

  final String label;
  final int durationSeconds;
}

class FocusScreen extends StatefulWidget {
  const FocusScreen({
    super.key,
    required this.activeTodos,
    required this.completedPomodoros,
    required this.onPomodoroCompleted,
  });

  final List<TodoItem> activeTodos;
  final int completedPomodoros;
  final VoidCallback onPomodoroCompleted;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  FocusMode _mode = FocusMode.focus;
  late int _remainingSeconds = _mode.durationSeconds;
  Timer? _timer;
  String? _selectedTaskId;

  bool get _isRunning => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _selectMode(FocusMode mode) {
    _timer?.cancel();
    _timer = null;
    setState(() {
      _mode = mode;
      _remainingSeconds = mode.durationSeconds;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _timer = null);
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _timer = null;
          _remainingSeconds = _mode.durationSeconds;
        });
        if (_mode == FocusMode.focus) {
          widget.onPomodoroCompleted();
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('${_mode.label} session finished!')),
          );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
    setState(() {});
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _remainingSeconds = _mode.durationSeconds;
    });
  }

  String _formatClock(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = 1 - (_remainingSeconds / _mode.durationSeconds);
    final validTaskId = widget.activeTodos.any((t) => t.id == _selectedTaskId)
        ? _selectedTaskId
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: <Widget>[
        SegmentedButton<FocusMode>(
          segments: FocusMode.values
              .map(
                (mode) => ButtonSegment<FocusMode>(
                  value: mode,
                  label: Text(mode.label),
                ),
              )
              .toList(),
          selected: <FocusMode>{_mode},
          onSelectionChanged: (selection) => _selectMode(selection.first),
        ),
        const SizedBox(height: 28),
        Center(
          child: SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                SizedBox(
                  width: 220,
                  height: 220,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 12,
                    backgroundColor: scheme.surfaceContainerHighest,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _formatClock(_remainingSeconds),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _mode.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _resetTimer,
              icon: const Icon(Icons.refresh),
              label: const Text('Reset'),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: _toggleTimer,
              icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(_isRunning ? 'Pause' : 'Start'),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Card(
          elevation: 0,
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Focus on task',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: validTaskId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('No specific task'),
                    ),
                    ...widget.activeTodos.map(
                      (item) => DropdownMenuItem<String?>(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _selectedTaskId = value),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    Icon(Icons.local_fire_department, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      'Completed focus sessions: ${widget.completedPomodoros}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
