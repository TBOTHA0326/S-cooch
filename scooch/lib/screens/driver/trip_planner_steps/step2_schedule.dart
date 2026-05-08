import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../models/trip.dart';

class Step2Schedule extends StatefulWidget {
  final Trip trip;
  final Function(Trip) onUpdate;

  const Step2Schedule({required this.trip, required this.onUpdate, super.key});

  @override
  State<Step2Schedule> createState() => _Step2ScheduleState();
}

class _Step2ScheduleState extends State<Step2Schedule> {
  late String _selectedSchedule;
  late Set<String> _selectedDays;
  late TimeOfDay _depTime;
  late TimeOfDay _retTime;

  final _scheduleOptions = ['daily', 'weekdays', 'weekly', 'custom_days', 'monthly'];
  final _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _selectedSchedule = widget.trip.schedule;
    _selectedDays = widget.trip.scheduleDays.toSet();
    _depTime = _parseTime(widget.trip.departureTime);
    _retTime = _parseTime(widget.trip.returnTime);
  }

  TimeOfDay _parseTime(String timeStr) {
    final parts = timeStr.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay time) => '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime(bool isDepart) async {
    final picked = await showTimePicker(context: context, initialTime: isDepart ? _depTime : _retTime);
    if (picked != null) {
      setState(() {
        if (isDepart) {
          _depTime = picked;
        } else {
          _retTime = picked;
        }
        _updateTrip();
      });
    }
  }

  void _updateTrip() {
    widget.onUpdate(widget.trip.copyWith(
      schedule: _selectedSchedule,
      scheduleDays: _selectedDays.toList(),
      departureTime: _formatTime(_depTime),
      returnTime: _formatTime(_retTime),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Schedule', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'How often do you make this trip?',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        ..._scheduleOptions.map((opt) {
          final selected = _selectedSchedule == opt;
          return GestureDetector(
            onTap: () => setState(() {
              _selectedSchedule = opt;
              _updateTrip();
            }),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary.withValues(alpha: 0.1) : AppColors.surface,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.textSecondary.withValues(alpha: 0.2),
                  width: selected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getLabelForSchedule(opt),
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          );
        }),
        if (_selectedSchedule == 'custom_days') ...[
          const SizedBox(height: 16),
          Text('Select days:', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _weekDays.map((day) {
              final selected = _selectedDays.contains(day);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) {
                    _selectedDays.remove(day);
                  } else {
                    _selectedDays.add(day);
                  }
                  _updateTrip();
                }),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.accent : AppColors.surface,
                    border: Border.all(
                      color: selected ? AppColors.accent : AppColors.textSecondary.withValues(alpha: 0.2),
                      width: selected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      day,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textPrimary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 24),
        Text('Times', style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(true),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Departure', style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(_depTime),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _pickTime(false),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.textSecondary.withValues(alpha: 0.2)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Return', style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 4),
                      Text(
                        _formatTime(_retTime),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _getLabelForSchedule(String opt) {
    switch (opt) {
      case 'daily':
        return 'Every day';
      case 'weekdays':
        return 'Weekdays (Mon-Fri)';
      case 'weekly':
        return 'Specific days each week';
      case 'custom_days':
        return 'Pick custom days';
      case 'monthly':
        return 'Monthly (specific date)';
      default:
        return opt;
    }
  }
}
