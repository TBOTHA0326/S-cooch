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
  late DateTime _startDate;
  DateTime? _endDate;
  bool _hasEndDate = false;

  static const _scheduleOptions = ['daily', 'weekdays', 'weekly', 'custom_days', 'monthly'];
  static const _weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _selectedSchedule = widget.trip.schedule;
    _selectedDays = widget.trip.scheduleDays.toSet();
    _depTime = _parseTime(widget.trip.departureTime);
    _retTime = _parseTime(widget.trip.returnTime);
    _startDate = widget.trip.startDate;
    _endDate = widget.trip.endDate;
    _hasEndDate = widget.trip.endDate != null;
  }

  TimeOfDay _parseTime(String t) {
    final parts = t.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _fmtDate(DateTime d) =>
      '${d.day} ${_monthName(d.month)} ${d.year}';

  String _monthName(int m) => const [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ][m];

  Future<void> _pickTime(bool isDepart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isDepart ? _depTime : _retTime,
    );
    if (picked != null) {
      setState(() {
        if (isDepart) { _depTime = picked; } else { _retTime = picked; }
        _updateTrip();
      });
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now = DateTime.now();
    final initial = isStart ? _startDate : (_endDate ?? _startDate.add(const Duration(days: 30)));
    final first = isStart ? now : _startDate.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
        } else {
          _endDate = picked;
        }
        _updateTrip();
      });
    }
  }

  void _updateTrip() {
    widget.onUpdate(widget.trip.copyWith(
      schedule: _selectedSchedule,
      scheduleDays: _selectedDays.toList(),
      departureTime: _fmtTime(_depTime),
      returnTime: _fmtTime(_retTime),
      startDate: _startDate,
      endDate: _hasEndDate ? _endDate : null,
    ));
  }

  Widget _timeTile({required String label, required TimeOfDay time, required bool isDepart}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _pickTime(isDepart),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            border: Border.all(color: AppColors.divider),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(isDepart ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                      size: 14, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(_fmtTime(time),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateTile({required String label, required DateTime? date, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          border: Border.all(color: date != null ? AppColors.primary.withValues(alpha: 0.4) : AppColors.divider),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 16, color: date != null ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 2),
                  Text(
                    date != null ? _fmtDate(date) : 'Tap to select',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: date != null ? AppColors.textPrimary : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Schedule', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text(
          'How often do you make this trip?',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),

        // Frequency options
        ..._scheduleOptions.map((opt) {
          final selected = _selectedSchedule == opt;
          return GestureDetector(
            onTap: () => setState(() { _selectedSchedule = opt; _updateTrip(); }),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.divider,
                  width: selected ? 1.5 : 1,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: selected ? AppColors.primary : AppColors.textTertiary,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _scheduleLabel(opt),
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                      color: selected ? AppColors.primary : AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        if (_selectedSchedule == 'custom_days') ...[
          const SizedBox(height: 12),
          Text('Select days', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _weekDays.map((day) {
              final selected = _selectedDays.contains(day);
              return GestureDetector(
                onTap: () => setState(() {
                  selected ? _selectedDays.remove(day) : _selectedDays.add(day);
                  _updateTrip();
                }),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : AppColors.surfaceVariant,
                    border: Border.all(color: selected ? AppColors.primary : AppColors.divider),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      day,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],

        const SizedBox(height: 24),
        Text('Departure & return times', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(children: [
          _timeTile(label: 'Departs', time: _depTime, isDepart: true),
          const SizedBox(width: 10),
          _timeTile(label: 'Returns', time: _retTime, isDepart: false),
        ]),

        const SizedBox(height: 24),
        Text('Trip dates', style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        _dateTile(
          label: 'Start date',
          date: _startDate,
          onTap: () => _pickDate(isStart: true),
        ),
        const SizedBox(height: 10),

        // End date toggle
        Row(
          children: [
            Switch(
              value: _hasEndDate,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() {
                _hasEndDate = v;
                if (!v) _endDate = null;
                _updateTrip();
              }),
            ),
            const SizedBox(width: 6),
            Text('Set an end date (optional)', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        if (_hasEndDate) ...[
          const SizedBox(height: 8),
          _dateTile(
            label: 'End date',
            date: _endDate,
            onTap: () => _pickDate(isStart: false),
          ),
        ],
      ],
    );
  }

  String _scheduleLabel(String opt) => switch (opt) {
    'daily'       => 'Every day',
    'weekdays'    => 'Weekdays (Mon–Fri)',
    'weekly'      => 'Weekly (same day each week)',
    'custom_days' => 'Custom days',
    'monthly'     => 'Monthly (specific date)',
    _             => opt,
  };
}
