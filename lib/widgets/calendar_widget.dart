import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/medicine.dart';

class CalendarWidget extends StatefulWidget {
  final DateTime selectedDay;
  final Function(DateTime) onDaySelected;
  final List<Medicine> medicines;

  const CalendarWidget({
    super.key,
    required this.selectedDay,
    required this.onDaySelected,
    required this.medicines,
  });

  @override
  State<CalendarWidget> createState() => _CalendarWidgetState();
}

class _CalendarWidgetState extends State<CalendarWidget> {
  DateTime get _now => DateTime.now();

  List<DateTime> get _week =>
      List.generate(7, (i) => _now.subtract(Duration(days: 3 - i)));

  bool _hasMed(DateTime date) {
    return widget.medicines.any((m) => m.isScheduledOn(date));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F6FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            DateFormat("d MMMM").format(widget.selectedDay),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E3A5F),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _week.map((date) {
              final isToday = date.day == _now.day &&
                  date.month == _now.month &&
                  date.year == _now.year;
              final isSelected = date.day == widget.selectedDay.day &&
                  date.month == widget.selectedDay.month &&
                  date.year == widget.selectedDay.year;
              final hasMed = _hasMed(date);

              return GestureDetector(
                onTap: () => widget.onDaySelected(date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 62,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF0174CF)
                        : isToday
                            ? const Color(0xFFA7C7E7)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isToday && !isSelected
                            ? 'Today'
                            : DateFormat('E').format(date)[0],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? Colors.white70
                              : const Color(0xFF0174CF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF1E3A5F),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: hasMed
                              ? (isSelected
                                  ? Colors.white
                                  : const Color(0xFF0174CF))
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
