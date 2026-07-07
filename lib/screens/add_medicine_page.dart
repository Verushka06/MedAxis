import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../utils/notification_service.dart';

class AddMedicinePage extends StatefulWidget {
  final Function(Medicine) onMedicineAdded;

  const AddMedicinePage({super.key, required this.onMedicineAdded});

  @override
  State<AddMedicinePage> createState() => _AddMedicinePageState();
}

class _AddMedicinePageState extends State<AddMedicinePage> {
  final _nameCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  List<DoseTime> _times = [];
  List<DateTime> _selectedDays = [];
  Color _selectedColor = pillColors[0];
  DateTime _calMonth = DateTime.now();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _dosageCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
              const ColorScheme.light(primary: Color(0xFF0174CF)),
        ),
        child: child!,
      ),
    );
    if (t != null) {
      setState(() => _times.add(DoseTime(hour: t.hour, minute: t.minute)));
    }
  }

  void _toggleDay(DateTime day) {
    setState(() {
      final exists = _selectedDays.any((d) =>
          d.year == day.year &&
          d.month == day.month &&
          d.day == day.day);
      if (exists) {
        _selectedDays.removeWhere((d) =>
            d.year == day.year &&
            d.month == day.month &&
            d.day == day.day);
      } else {
        _selectedDays.add(day);
      }
    });
  }

  void _save() {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnack('Please enter medicine name');
      return;
    }
    if (_times.isEmpty) {
      _showSnack('Please add at least one reminder time');
      return;
    }
    if (_selectedDays.isEmpty) {
      _showSnack('Please select at least one day');
      return;
    }

    final med = Medicine(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim(),
      instruction: _noteCtrl.text.trim(),
      times: _times,
      scheduledDays: _selectedDays,
      color: _selectedColor,
    );

    widget.onMedicineAdded(med);
    _showSnack('✅ ${med.name} added!',
        color: const Color(0xFF10B981));

    setState(() {
      _nameCtrl.clear();
      _dosageCtrl.clear();
      _noteCtrl.clear();
      _times = [];
      _selectedDays = [];
      _selectedColor = pillColors[0];
    });
  }

  void _showSnack(String msg, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color ?? const Color(0xFFEF4444),
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  String _monthName(int m) {
    const n = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return n[m - 1];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── HEADER ──
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(25, 30, 20, 28),
                decoration: const BoxDecoration(
                  color: Color(0xFFA7C7E7),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(40),
                    bottomRight: Radius.circular(40),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("MedAxis",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            letterSpacing: 1)),
                    SizedBox(height: 8),
                    Text(
                      "Add Medicine",
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0174CF)),
                    ),
                    SizedBox(height: 4),
                    Text("Set up reminders for your medications",
                        style: TextStyle(
                            color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── DETAILS ──
                    _card(children: [
                      _sectionTitle(
                          'Medicine Details', Icons.medication_rounded),
                      const SizedBox(height: 14),
                      _field(_nameCtrl, 'Medicine Name *',
                          Icons.local_pharmacy_outlined),
                      const SizedBox(height: 10),
                      _field(_dosageCtrl, 'Dosage (e.g. 500mg)',
                          Icons.straighten_outlined),
                      const SizedBox(height: 10),
                      _field(_noteCtrl,
                          'Instructions (e.g. After food)',
                          Icons.notes_outlined),
                    ]),

                    const SizedBox(height: 14),

                    // ── COLOUR ──
                    _card(children: [
                      _sectionTitle('Colour', Icons.palette_outlined),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: pillColors.map((c) {
                          final sel = c == _selectedColor;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedColor = c),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: sel ? 36 : 30,
                              height: sel ? 36 : 30,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: sel
                                    ? Border.all(
                                        color: Colors.white, width: 3)
                                    : null,
                                boxShadow: sel
                                    ? [
                                        BoxShadow(
                                            color: c.withOpacity(0.5),
                                            blurRadius: 10)
                                      ]
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ]),

                    const SizedBox(height: 14),

                    // ── TIMES ──
                    _card(children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _sectionTitle('Reminder Times',
                              Icons.access_time_rounded),
                          GestureDetector(
                            onTap: _pickTime,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0174CF),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Row(
                                children: [
                                  Icon(Icons.add,
                                      size: 14, color: Colors.white),
                                  SizedBox(width: 4),
                                  Text('Add Time',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_times.isEmpty)
                        Center(
                          child: Text('No times added yet',
                              style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 13)),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _times.map((t) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F6FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFF0174CF)
                                        .withOpacity(0.3)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(t.timeOfDay.format(context),
                                      style: const TextStyle(
                                          color: Color(0xFF0174CF),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13)),
                                  const SizedBox(width: 4),
                                  Text(t.label,
                                      style: TextStyle(
                                          color: Colors.grey.shade400,
                                          fontSize: 11)),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () => setState(
                                        () => _times.remove(t)),
                                    child: const Icon(Icons.close,
                                        size: 14, color: Colors.grey),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ]),

                    const SizedBox(height: 14),

                    // ── DAYS ──
                    _card(children: [
                      _sectionTitle('Schedule Days',
                          Icons.calendar_today_outlined),
                      const SizedBox(height: 12),
                      _buildDayPicker(),
                      const SizedBox(height: 6),
                      Text(
                        '${_selectedDays.length} day(s) selected',
                        style: const TextStyle(
                            color: Color(0xFF0174CF), fontSize: 12),
                      ),
                    ]),

                    const SizedBox(height: 20),

                    // ── SAVE ──
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0174CF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          elevation: 4,
                          shadowColor: const Color(0xFF0174CF)
                              .withOpacity(0.4),
                        ),
                        child: const Text('Save & Set Reminders',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayPicker() {
    final firstDay = DateTime(_calMonth.year, _calMonth.month, 1);
    final daysInMonth =
        DateTime(_calMonth.year, _calMonth.month + 1, 0).day;
    final startWeekday = firstDay.weekday;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => setState(() => _calMonth =
                  DateTime(_calMonth.year, _calMonth.month - 1, 1)),
              child: const Icon(Icons.chevron_left,
                  color: Color(0xFF0174CF)),
            ),
            Text(
              '${_monthName(_calMonth.month)} ${_calMonth.year}',
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E3A5F)),
            ),
            GestureDetector(
              onTap: () => setState(() => _calMonth =
                  DateTime(_calMonth.year, _calMonth.month + 1, 1)),
              child: const Icon(Icons.chevron_right,
                  color: Color(0xFF0174CF)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
              .map((d) => SizedBox(
                    width: 32,
                    child: Center(
                      child: Text(d,
                          style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 4),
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
            final date =
                DateTime(_calMonth.year, _calMonth.month, day);
            final isSelected = _selectedDays.any((d) =>
                d.year == date.year &&
                d.month == date.month &&
                d.day == date.day);

            return GestureDetector(
              onTap: () => _toggleDay(date),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF0174CF)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF1E3A5F),
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF0174CF)),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E3A5F))),
      ],
    );
  }

  Widget _field(
      TextEditingController ctrl, String hint, IconData icon) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(fontSize: 14, color: Color(0xFF1E3A5F)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle:
            TextStyle(color: Colors.grey.shade400, fontSize: 13),
        prefixIcon:
            Icon(icon, size: 18, color: const Color(0xFF0174CF)),
        filled: true,
        fillColor: const Color(0xFFF0F6FF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
      ),
    );
  }
}
