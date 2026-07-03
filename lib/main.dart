import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MedicationReminder {
  MedicationReminder({
    required this.name,
    required this.time,
    this.taken = false,
  });

  String name;
  TimeOfDay time;
  bool taken;

  Map<String, dynamic> toJson() => {
        'name': name,
        'hour': time.hour,
        'minute': time.minute,
        'taken': taken,
      };

  factory MedicationReminder.fromJson(Map<String, dynamic> json) {
    return MedicationReminder(
      name: json['name'] as String? ?? '',
      time: TimeOfDay(
        hour: json['hour'] as int? ?? 0,
        minute: json['minute'] as int? ?? 0,
      ),
      taken: json['taken'] as bool? ?? false,
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pengingat Obat',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Pengingat Obat'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final List<MedicationReminder> _reminders = [];
  bool _loading = true;
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  Future<void> _loadReminders() async {
    _prefs = await SharedPreferences.getInstance();
    final stored = _prefs.getString('medication_reminders');
    if (stored != null) {
      final decoded = jsonDecode(stored) as List<dynamic>;
      _reminders.clear();
      _reminders.addAll(
        decoded
            .map((item) => MedicationReminder.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
    }
    setState(() {
      _loading = false;
    });
  }

  Future<void> _saveReminders() async {
    final encoded = jsonEncode(_reminders.map((reminder) => reminder.toJson()).toList());
    await _prefs.setString('medication_reminders', encoded);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _showAddReminderDialog() async {
    final nameController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Tambah Pengingat Obat'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama obat',
                    hintText: 'Contoh: Vitamin C',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Waktu: ${_formatTime(selectedTime)}'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedTime = time;
                          });
                        }
                      },
                      child: const Text('Ubah'),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: nameController.text.trim().isEmpty
                    ? null
                    : () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;
                        setState(() {
                          _reminders.add(
                            MedicationReminder(name: name, time: selectedTime),
                          );
                        });
                        await _saveReminders();
                        Navigator.of(context).pop();
                      },
                child: const Text('Simpan'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _toggleTaken(int index) async {
    setState(() {
      _reminders[index].taken = !_reminders[index].taken;
    });
    await _saveReminders();
  }

  Future<void> _deleteReminder(int index) async {
    setState(() {
      _reminders.removeAt(index);
    });
    await _saveReminders();
  }

  Future<void> _clearAllReminders() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus semua'),
          content: const Text('Yakin ingin menghapus semua pengingat obat?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      setState(() {
        _reminders.clear();
      });
      await _saveReminders();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_reminders.isNotEmpty)
            IconButton(
              onPressed: _clearAllReminders,
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Hapus semua',
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _reminders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.medication, size: 72, color: Colors.teal),
                        const SizedBox(height: 16),
                        const Text(
                          'Belum ada pengingat obat.\nTambahkan jadwal minum obat agar kamu tidak lupa.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: _showAddReminderDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Pengingat'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _reminders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final reminder = _reminders[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        leading: Icon(
                          reminder.taken ? Icons.check_circle : Icons.medical_services,
                          color: reminder.taken ? Colors.green : Colors.teal,
                          size: 32,
                        ),
                        title: Text(reminder.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('Waktu: ${_formatTime(reminder.time)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _deleteReminder(index),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Hapus',
                            ),
                            IconButton(
                              onPressed: () => _toggleTaken(index),
                              icon: Icon(
                                reminder.taken ? Icons.undo : Icons.check,
                                color: reminder.taken ? Colors.orange : Colors.green,
                              ),
                              tooltip: reminder.taken ? 'Batalkan' : 'Tandai sudah minum',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddReminderDialog,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
    );
  }
}
