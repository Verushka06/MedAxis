import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../utils/notification_service.dart';
import '../widgets/calendar_widget.dart';

class HomeScreen extends StatefulWidget {
  final List<Medicine> medicines;
  final Function(List<Medicine>) onMedicinesUpdated;

  const HomeScreen({
    super.key,
    required this.medicines,
    required this.onMedicinesUpdated,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDay = DateTime.now();

  List<Medicine> get _todayMeds =>
      widget.medicines.where((m) => m.isScheduledOn(_selectedDay)).toList();

  int get _takenCount => _todayMeds.fold(
      0, (sum, m) => sum + m.times.where((d) => d.taken).length);

  int get _totalCount =>
      _todayMeds.fold(0, (sum, m) => sum + m.times.length);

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
          '${med.name} (${med.dosage}) was marked as TAKEN at '
          '${TimeOfDay(hour: now.hour, minute: now.minute).format(context)}.\n'
          'Scheduled time: ${dose.timeOfDay.format(context)}\n'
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

  void _snooze(Medicine med, DoseTime dose) async {
    if (dose.snoozeCount >= 2) {
      await sendCaregiverEmail(
        subject: '⚠️ Snooze Limit Reached: ${med.name}',
        message:
            '${med.name} has been snoozed the maximum number of times (2). '
            'Patient may not be taking their medicine.\n'
            'Scheduled: ${dose.timeOfDay.format(context)}\n'
            'Date: ${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year}',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Caregiver has been alerted!'),
            backgroundColor: Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final meds = List<Medicine>.from(widget.medicines);
    setState(() => dose.snoozeCount++);
    widget.onMedicinesUpdated(meds);

    await scheduleSnoozeNotification(med, dose);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('⏰ Snoozed 10 min (${dose.snoozeCount}/2 used)'),
          backgroundColor: const Color(0xFFF59E0B),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: CalendarWidget(
                  selectedDay: _selectedDay,
                  onDaySelected: (day) => setState(() => _selectedDay = day),
                  medicines: widget.medicines,
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildUpcomingMedicinesCard(),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      height: 200,
      padding: const EdgeInsets.fromLTRB(25, 30, 20, 0),
      decoration: const BoxDecoration(
        color: Color(0xFFA7C7E7),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "MedAxis",
                style: TextStyle(
                    color: Colors.white, fontSize: 16, letterSpacing: 1),
              ),
              const SizedBox(height: 12),
              const Text(
                "How are you\nfeeling today?",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0174CF),
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              if (_totalCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$_takenCount/$_totalCount taken today',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF0174CF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Image.asset(
              'assets/images/doctor.png',
              height: 160,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingMedicinesCard() {
    final todayMeds = _todayMeds;
    final pending = todayMeds
        .expand((m) => m.times.where((d) => !d.taken).map((d) => (m, d)))
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Upcoming Medicine",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E3A5F),
            ),
          ),
          const SizedBox(height: 12),
          if (pending.isEmpty)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF10B981), size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  todayMeds.isEmpty
                      ? 'No medicines today!'
                      : 'All medicines taken! 🎉',
                  style: TextStyle(fontSize: 15, color: Colors.grey[600]),
                ),
              ],
            )
          else
            Column(
              children: pending
                  .take(3)
                  .map((record) =>
                      _buildPendingDoseRow(record.$1, record.$2))
                  .toList(),
            ),
          if (pending.length > 3) ...[
            const SizedBox(height: 8),
            Center(
              child: Text(
                '+${pending.length - 3} more',
                style: const TextStyle(
                    color: Color(0xFF0174CF),
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPendingDoseRow(Medicine med, DoseTime dose) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: med.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Icon(Icons.medication_rounded, color: med.color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(med.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: Color(0xFF1E3A5F))),
                Text(
                  '${med.dosage} · ${dose.timeOfDay.format(context)} · ${dose.label}',
                  style:
                      TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _snooze(med, dose),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withOpacity(0.4)),
              ),
              child: const Icon(Icons.snooze_rounded,
                  size: 14, color: Color(0xFFF59E0B)),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => _markTaken(med, dose),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF0174CF),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF0174CF).withOpacity(0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2))
                ],
              ),
              child: const Text('Take',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
