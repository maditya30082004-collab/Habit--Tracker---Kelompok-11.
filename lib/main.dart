import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const HabitTrackerApp());

// ===================== MODEL =====================
class Habit {
  final String id;
  String name;
  Set<String> doneDates; // format yyyy-MM-dd

  Habit({required this.id, required this.name, Set<String>? doneDates})
      : doneDates = doneDates ?? {};

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'doneDates': doneDates.toList()};

  factory Habit.fromJson(Map<String, dynamic> j) => Habit(
        id: j['id'],
        name: j['name'],
        doneDates: Set<String>.from(j['doneDates'] ?? []),
      );

  bool isDone(DateTime d) => doneDates.contains(dateKey(d));

  /// Streak = jumlah hari berturut-turut yang dicentang.
  /// Jika hari ini belum dicentang, hitung mundur mulai kemarin.
  int get streak {
    var d = DateTime.now();
    if (!isDone(d)) d = DateTime(d.year, d.month, d.day - 1);
    var count = 0;
    while (isDone(d)) {
      count++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return count;
  }
}

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _hari = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _hariPendek = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
const _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
];

// ===================== APP =====================
class HabitTrackerApp extends StatelessWidget {
  const HabitTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habit Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        colorScheme: const ColorScheme.dark(primary: Color(0xFF4ADE45)),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _storageKey = 'habits_v1';
  static const green = Color(0xFF4ADE45);
  static const card = Color(0xFF131C2E);

  List<Habit> habits = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  // ---------- Local storage (SharedPreferences) ----------
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      habits = list.map((e) => Habit.fromJson(e)).toList();
    }
    setState(() => loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _storageKey, jsonEncode(habits.map((h) => h.toJson()).toList()));
  }

  // ---------- Aksi ----------
  void _toggleToday(Habit h) {
    final key = dateKey(DateTime.now());
    setState(() {
      h.doneDates.contains(key) ? h.doneDates.remove(key) : h.doneDates.add(key);
    });
    _save();
  }

  Future<void> _addHabit() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Habit'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Contoh: Olahraga 30 menit'),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) {
      setState(() => habits.add(Habit(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name.trim())));
      _save();
    }
  }

  Future<void> _deleteHabit(Habit h) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus habit?'),
        content: Text('"${h.name}" beserta riwayatnya akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok == true) {
      setState(() => habits.remove(h));
      _save();
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final doneToday = habits.where((h) => h.isDone(now)).length;
    final total = habits.length;

    return Scaffold(
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Header
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: const BoxDecoration(
                      color: green,
                      borderRadius:
                          BorderRadius.vertical(bottom: Radius.circular(20)),
                    ),
                    child: const Text('Habit Tracker',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                          '${_hari[now.weekday - 1]}, ${now.day} ${_bulan[now.month - 1]}',
                          style: const TextStyle(color: Colors.white60)),
                    ),
                  ),
                  // Daftar habit
                  Expanded(
                    child: habits.isEmpty
                        ? const Center(
                            child: Text('Belum ada habit.\nTekan + untuk menambah.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white54)))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: habits.length,
                            itemBuilder: (_, i) => _habitTile(habits[i], now),
                          ),
                  ),
                  // Progress indicator
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: green.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      children: [
                        Text('Today: $doneToday/$total',
                            style: const TextStyle(
                                color: green, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : doneToday / total,
                            minHeight: 8,
                            backgroundColor: Colors.white12,
                            color: green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: green,
        foregroundColor: Colors.black,
        onPressed: _addHabit,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _habitTile(Habit h, DateTime now) {
    final done = h.isDone(now);
    // Weekly view: Senin - Minggu minggu ini
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(8, 8, 4, 8),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Checkbox(
            value: done,
            activeColor: green,
            checkColor: Colors.black,
            onChanged: (_) => _toggleToday(h),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.name,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: done ? Colors.white38 : Colors.white,
                        decoration: done ? TextDecoration.lineThrough : null)),
                const SizedBox(height: 6),
                Row(
                  children: List.generate(7, (i) {
                    final d = DateTime(monday.year, monday.month, monday.day + i);
                    final isDone = h.isDone(d);
                    final isToday = dateKey(d) == dateKey(now);
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone ? green : Colors.transparent,
                          border: Border.all(
                              color: isToday ? green : Colors.white24, width: 1.5),
                        ),
                        child: Text(_hariPendek[i],
                            style: TextStyle(
                                fontSize: 9,
                                color: isDone ? Colors.black : Colors.white54)),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          // Streak counter
          Text('🔥 ${h.streak}',
              style: const TextStyle(
                  color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white38),
            onPressed: () => _deleteHabit(h),
          ),
        ],
      ),
    );
  }
}
