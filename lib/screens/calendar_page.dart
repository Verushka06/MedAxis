import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../utils/notification_service.dart';

class CalendarPage extends StatefulWidget {
  final List<Medicine> medicines;
  final Function(List<Medicine>) onMedicinesUpdated;

  const CalendarPage({
    super.key,
    required this.medicines,
    required this.onMedicinesUpdated,
  });

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _selectedDay = DateTime.now();

  List<Medicine> get _dayMeds =>
      widget.medicines.where((m) => m.isScheduledOn(_selectedDay)).toList();

  Set<int> _scheduledDaysInMonth() {
    final s = <int>{};
    for (final med in widget.medicines) {
      for (final d in med.scheduledDays) {
        if (d.month == _selectedDay.month && d.year == _selectedDay.year) {
          s.add(d.day);
        }
      }
    }
    return s;
  }

  String _monthName(int m) {
    const n = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return n[m - 1];
  }

  void _markTaken(Medicine med, DoseTime dose) async {
    final meds = List<Medicine>.from(widget.medicines);
    setState(() {
      dose.taken = true;
      dose.takenAt = DateTime.now();
    });
    widget.onMedicinesUpdated(meds);

    final now = DateTime.now();
    await sendCaregiverEmail(
      subject: '✅ Medicine Taken: ${med.name}',
      message:
          '${med.name} (${med.dosage}) was TAKEN at '
          '${TimeOfDay(hour: now.hour, minute: now.minute).format(context)}.\n'
          'Date: ${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year}',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${med.name} marked as taken!'),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final firstDay = DateTime(_selectedDay.year, _selectedDay.month, 1);
    final daysInMonth =
        DateTime(_selectedDay.year, _selectedDay.month + 1, 0).day;
    final startWeekday = firstDay.weekday;
    final scheduledDays = _scheduledDaysInMonth();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── HEADER ──
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                decoration: const BoxDecoration(
                  color: Color(0xFFA7C7E7),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("MedAxis",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              letterSpacing: 1)),
                    ),
                    const SizedBox(height: 4),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Calendar",
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0174CF)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Month navigation
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => _selectedDay = DateTime(
                              _selectedDay.year, _selectedDay.month - 1, 1)),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.chevron_left,
                                color: Colors.white),
                          ),
                        ),
                        Text(
                          '${_monthName(_selectedDay.month)} ${_selectedDay.year}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _selectedDay = DateTime(
                              _selectedDay.year, _selectedDay.month + 1, 1)),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.chevron_right,
                                color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Day headers
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map((d) => SizedBox(
                                width: 36,
                                child: Center(
                                  child: Text(d,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    // Calendar grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7, childAspectRatio: 1),
                      itemCount: daysInMonth + startWeekday - 1,
                      itemBuilder: (ctx, index) {
                        if (index < startWeekday - 1) return const SizedBox();
                        final day = index - startWeekday + 2;
                        final date = DateTime(
                            _selectedDay.year, _selectedDay.month, day);
                        final isSelected = date.day == _selectedDay.day;
                        final isToday = date.day == now.day &&
                            date.month == now.month &&
                            date.year == now.year;
                        final hasMed = scheduledDays.contains(day);

                        return GestureDetector(
                          onTap: () =>
                              setState(() => _selectedDay = date),
                          child: Container(
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : isToday
                                      ? Colors.white.withOpacity(0.2)
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$day',
                                  style: TextStyle(
                                    color: isSelected
                                        ? const Color(0xFF0174CF)
                                        : Colors.white,
                                    fontWeight: isSelected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                                if (hasMed)
                                  Container(
                                    width: 4,
                                    height: 4,
                                    margin: const EdgeInsets.only(top: 2),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF0174CF)
                                          : Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // ── MEDICINES LIST ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Medicines on ${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year}',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A5F)),
                ),
              ),
            ),

            if (_dayMeds.isEmpty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.event_available_rounded,
                            size: 48, color: Colors.grey.shade300),
                        const SizedBox(height: 10),
                        Text('No medicines scheduled',
                            style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildMedCard(_dayMeds[i]),
                  childCount: _dayMeds.length,
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildMedCard(Medicine med) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: med.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.medication_rounded,
                      color: med.color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(med.name,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E3A5F))),
                      Text(med.dosage,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
                if (med.instruction.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(med.instruction,
                        style: const TextStyle(
                            fontSize: 10, color: Color(0xFF0174CF))),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey.shade100),
          ...med.times.map((dose) => _buildDoseRow(med, dose)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildDoseRow(Medicine med, DoseTime dose) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F6FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    size: 13, color: Color(0xFF0174CF)),
                const SizedBox(width: 3),
                Text(dose.timeOfDay.format(context),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0174CF))),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(dose.label,
              style:
                  TextStyle(fontSize: 11, color: Colors.grey.shade400)),
          const Spacer(),
          if (dose.taken)
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 13, color: Color(0xFF10B981)),
                  SizedBox(width: 3),
                  Text('Taken',
                      style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF10B981),
                          fontWeight: FontWeight.w600)),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: () => _markTaken(med, dose),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0174CF),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF0174CF).withOpacity(0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2))
                  ],
                ),
                child: const Text('Take',
                    style: TextStyle(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }
}
