import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'calendar_page.dart';
import 'add_medicine_page.dart';
import 'to_take_page.dart';
import 'profile_page.dart';
import '../models/medicine.dart';
import '../utils/notification_service.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int currentIndex = 0;
  List<Medicine> medicines = [];

  @override
  void initState() {
    super.initState();
    _loadMedicines();
  }

  Future<void> _loadMedicines() async {
    final meds = await MedStorage.load();
    setState(() => medicines = meds);
  }

  Future<void> _saveMedicines() async {
    await MedStorage.save(medicines);
  }

  void _addMedicine(Medicine med) async {
    setState(() => medicines.add(med));
    await _saveMedicines();
    for (final day in med.scheduledDays) {
      for (final dose in med.times) {
        await scheduleNotification(med, dose, day);
      }
    }
  }

  void _updateMedicines(List<Medicine> updated) {
    setState(() => medicines = updated);
    _saveMedicines();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(
        medicines: medicines,
        onMedicinesUpdated: _updateMedicines,
      ),
      CalendarPage(
        medicines: medicines,
        onMedicinesUpdated: _updateMedicines,
      ),
      AddMedicinePage(onMedicineAdded: _addMedicine),
      ToTakePage(
        medicines: medicines,
        onMedicinesUpdated: _updateMedicines,
      ),
      const ProfilePage(),
    ];

    return Scaffold(
      body: pages[currentIndex],
      bottomNavigationBar: Container(
        height: 75,
        decoration: BoxDecoration(
          color: const Color(0xFFA7C7E7),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.10), blurRadius: 10)
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _navItem(Icons.home_rounded, 0),
            _navItem(Icons.calendar_today_rounded, 1),
            _navItem(Icons.add_rounded, 2, isCenter: true),
            _navItem(Icons.checklist_rounded, 3),
            _navItem(Icons.person_rounded, 4),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, int index, {bool isCenter = false}) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => currentIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 50,
        width: 50,
        decoration: BoxDecoration(
          color: isCenter ? const Color(0xFF0174CF) : Colors.transparent,
          shape: BoxShape.circle,
          boxShadow: isCenter && isSelected
              ? [
                  BoxShadow(
                      color: const Color(0xFF0174CF).withOpacity(0.4),
                      blurRadius: 10,
                      offset: const Offset(0, 3))
                ]
              : null,
        ),
        child: Icon(
          icon,
          size: 26,
          color: isSelected && !isCenter
              ? const Color(0xFF0174CF)
              : Colors.white,
        ),
      ),
    );
  }
}
