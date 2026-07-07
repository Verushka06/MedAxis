import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../utils/notification_service.dart';

class ToTakePage extends StatefulWidget {
  final List<Medicine> medicines;
  final Function(List<Medicine>) onMedicinesUpdated;

  const ToTakePage({
    super.key,
    required this.medicines,
    required this.onMedicinesUpdated,
  });

  @override
  State<ToTakePage> createState() => _ToTakePageState();
}

class _ToTakePageState extends State<ToTakePage> {
  final DateTime _today = DateTime.now();

  List<(Medicine, DoseTime)> get _pending {
    return widget.medicines
        .where((m) => m.isScheduledOn(_today))
        .expand((m) =>
            m.times.where((d) => !d.taken).map((d) => (m, d)))
        .toList()
      ..sort((a, b) {
        final aMin = a.$2.hour * 60 + a.$2.minute;
        final bMin = b.$2.hour * 60 + b.$2.minute;
        return aMin.compareTo(bMin);
      });
  }

  List<(Medicine, DoseTime)> get _taken {
    return widget.medicines
        .where((m) => m.isScheduledOn(_today))
        .expand(
            (m) => m.times.where((d) => d.taken).map((d) => (m, d)))
        .toList();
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
          '${TimeOfDay(hour: now.hour, minute: now.minute).format(context)}.',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('✅ ${med.name} marked as taken!'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  void _snooze(Medicine med, DoseTime dose) async {
    if (dose.snoozeCount >= 2) {
      await sendCaregiverEmail(
        subject: '⚠️ Snooze Limit: ${med.name}',
        message:
            '${med.name} snoozed max times. Patient may not be taking medicine.',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('⚠️ Caregiver alerted!'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ));
      }
      return;
    }

    final meds = List<Medicine>.from(widget.medicines);
    setState(() => dose.snoozeCount++);
    widget.onMedicinesUpdated(meds);

    await scheduleSnoozeNotification(med, dose);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text('⏰ Snoozed 10 min (${dose.snoozeCount}/2 used)'),
        backgroundColor: const Color(0xFFF59E0B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final pending = _pending;
    final taken = _taken;
    final total = pending.length + taken.length;
    final progress = total == 0 ? 0.0 : taken.length / total;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── HEADER ──
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(25, 30, 25, 28),
                decoration: const BoxDecoration(
                  color: Color(0xFFA7C7E7),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("MedAxis",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            letterSpacing: 1)),
                    const SizedBox(height: 8),
                    const Text(
                      "To Take",
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0174CF)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 10,
                              backgroundColor:
                                  Colors.white.withOpacity(0.4),
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                      Color(0xFF0174CF)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${taken.length}/$total',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pending.isEmpty
                          ? 'All done for today! 🎉'
                          : '${pending.length} remaining today',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

            // ── PENDING ──
            if (pending.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    'Pending (${pending.length})',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E3A5F)),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) =>
                      _buildPendingCard(pending[i].$1, pending[i].$2),
                  childCount: pending.length,
                ),
              ),
            ],

            // ── TAKEN ──
            if (taken.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Text(
                    'Taken (${taken.length})',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E3A5F)),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) =>
                      _buildTakenCard(taken[i].$1, taken[i].$2),
                  childCount: taken.length,
                ),
              ),
            ],

            // ── EMPTY STATE ──
            if (pending.isEmpty && taken.isEmpty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(50),
                    child: Column(
                      children: [
                        Icon(Icons.medication_outlined,
                            size: 60, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text('No medicines scheduled today',
                            style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 15)),
                      ],
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingCard(Medicine med, DoseTime dose) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: med.color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: med.color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.medication_rounded,
                color: med.color, size: 26),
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
                const SizedBox(height: 2),
                Text(
                  '${med.dosage} · ${dose.timeOfDay.format(context)} · ${dose.label}',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade500),
                ),
                if (dose.snoozeCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Snoozed ${dose.snoozeCount}/2 times',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFFF59E0B)),
                    ),
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _snooze(med, dose),
            child: Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: const Color(0xFFF59E0B).withOpacity(0.4)),
              ),
              child: const Icon(Icons.snooze_rounded,
                  size: 16, color: Color(0xFFF59E0B)),
            ),
          ),
          GestureDetector(
            onTap: () => _markTaken(med, dose),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0174CF),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF0174CF).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3))
                ],
              ),
              child: const Text('Take',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTakenCard(Medicine med, DoseTime dose) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(18),
        border:
            Border.all(color: const Color(0xFF10B981).withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.check_circle_rounded,
                color: Color(0xFF10B981), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(med.name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E3A5F))),
                Text(
                  '${med.dosage} · ${dose.timeOfDay.format(context)}',
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade500),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text('Taken ✓',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF10B981),
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
