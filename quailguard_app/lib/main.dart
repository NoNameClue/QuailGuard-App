import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';
import 'firebase_options.dart';
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;
  themeNotifier.value = isDarkMode ? ThemeMode.dark : ThemeMode.light;
  runApp(const QuailGuardApp());
}
class QuailGuardApp extends StatelessWidget {
  const QuailGuardApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return MaterialApp(
          title: 'QuailGuards Dashboard',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal, brightness: Brightness.light),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
            ),
            useMaterial3: true,
            fontFamily: 'Roboto',
            scaffoldBackgroundColor: Colors.grey.shade100,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.dark,
              primary: Colors.teal.shade400,
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: Colors.blueGrey.shade900,
              foregroundColor: Colors.tealAccent.shade100,
            ),
            useMaterial3: true,
            fontFamily: 'Roboto',
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );
    _animationController.forward();
    Timer(const Duration(milliseconds: 1500), () {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, __, ___) => const MainLayoutScreen(),
          transitionsBuilder: (_, animation, __, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    });
  }
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/app_icon.png',
                  width: 140,
                  height: 140,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(Icons.egg_alt, size: 140, color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(height: 24),
                Text(
                  'QuailGuard AI',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: 40,
                  height: 40,
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                    strokeWidth: 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({super.key});
  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}
class _MainLayoutScreenState extends State<MainLayoutScreen> {
  late SharedPreferences prefs;
  int _selectedIndex = 0;
  String _sortOption = 'Newest First';
  String? _selectedDateString;
  final Map<String, String> _customBatchNames = {};
  @override
  void initState() {
    super.initState();
    _loadCustomNames();
  }
  Future<void> _loadCustomNames() async {
    prefs = await SharedPreferences.getInstance();
    setState(() {
      String? namesJson = prefs.getString('customBatchNames');
      if (namesJson != null) {
        _customBatchNames.addAll(Map<String, String>.from(jsonDecode(namesJson)));
      }
    });
  }
  void _saveBatchNames() => prefs.setString('customBatchNames', jsonEncode(_customBatchNames));
  int _timeValue(String timeStr) {
    try {
      List<String> parts = timeStr.split(' ');
      List<String> hm = parts[0].split(':');
      int h = int.parse(hm[0]);
      int m = int.parse(hm[1]);
      if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
      if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
      return h * 60 + m;
    } catch (_) {
      return 0;
    }
  }
  Future<void> _refreshHistory() async {
    await FirebaseFirestore.instance
        .collection('machines')
        .doc('quailguard_01')
        .collection('batches')
        .get(const GetOptions(source: Source.server));
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('QuailGuard AI', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        elevation: 0,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Theme.of(context).cardColor,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.history_rounded), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('machines').doc('quailguard_01').snapshots(),
        builder: (context, statusSnapshot) {
          Map<String, dynamic> liveData = {
            "status": "AWAITING DATA",
            "grade_a": 0,
            "reject": 0,
            "rotten": 0,
            "health_warning": "No active batch stream.",
          };
          if (statusSnapshot.hasData && statusSnapshot.data!.exists) {
            final data = statusSnapshot.data!.data() as Map<String, dynamic>?;
            if (data != null) {
              liveData = {
                "status": data['status'] ?? "READY",
                "grade_a": data['grade_a'] ?? 0,
                "reject": data['reject'] ?? 0,
                "rotten": data['rotten'] ?? 0,
                "health_warning": data['health_warning'] ?? "Normal bounds.",
              };
            }
          }
          final List<Widget> pages = [
            _buildDashboardView(liveData),
            _buildHistoryView(),
            _buildSettingsView(),
          ];
          return IndexedStack(
            index: _selectedIndex,
            children: pages,
          );
        },
      ),
    );
  }
  Widget _buildDashboardView(Map<String, dynamic> liveData) {
    bool isRunning = liveData['status'] == "RUNNING";
    Color statusColor = isRunning ? Colors.blue : Colors.green;
    String displayStatus = liveData['status'];
    String gradeA = liveData['grade_a'].toString();
    String reject = liveData['reject'].toString();
    String rotten = liveData['rotten'].toString();
    String healthMsg = liveData['health_warning'];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [statusColor.withOpacity(0.8), statusColor]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: statusColor.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_done, color: Colors.white, size: 32),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("CLOUD STATUS", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(displayStatus, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text("LATEST BATCH TOTALS", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildModernCounter("Grade A", gradeA, Colors.green, Icons.check_circle),
              const SizedBox(width: 12),
              _buildModernCounter("Reject", reject, Colors.orange, Icons.warning_rounded),
              const SizedBox(width: 12),
              _buildModernCounter("Rotten", rotten, Colors.red, Icons.cancel),
            ],
          ),
          const SizedBox(height: 24),
          const Text("AVIAN HEALTH ANALYSIS", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.biotech, color: Theme.of(context).colorScheme.primary, size: 28),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Inference Assessment", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(healthMsg, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildModernCounter(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Icon(icon, color: color.withOpacity(0.8), size: 28),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDateString = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }
  Widget _buildHistoryView() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('machines')
          .doc('quailguard_01')
          .collection('batches')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        List<Map<String, dynamic>> batches = [];
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            data['docId'] = doc.id;
            batches.add(data);
          }
        }
        List<Map<String, dynamic>> filteredHistory = [];
        for (var item in batches) {
          if (_selectedDateString == null || item['date'] == _selectedDateString) {
            filteredHistory.add(item);
          }
        }
        if (_sortOption == 'Newest First') {
          filteredHistory.sort((a, b) {
            int dateCmp = (b['date'] ?? '').compareTo(a['date'] ?? '');
            if (dateCmp != 0) return dateCmp;
            return _timeValue(b['time'] ?? '').compareTo(_timeValue(a['time'] ?? ''));
          });
        } else if (_sortOption == 'Oldest First') {
          filteredHistory.sort((a, b) {
            int dateCmp = (a['date'] ?? '').compareTo(b['date'] ?? '');
            if (dateCmp != 0) return dateCmp;
            return _timeValue(a['time'] ?? '').compareTo(_timeValue(b['time'] ?? ''));
          });
        } else if (_sortOption == 'A to Z') {
          filteredHistory.sort((a, b) {
            String nameA = _customBatchNames[a['batch'].toString()] ?? "Batch #${a['batch']}";
            String nameB = _customBatchNames[b['batch'].toString()] ?? "Batch #${b['batch']}";
            return nameA.toLowerCase().compareTo(nameB.toLowerCase());
          });
        } else if (_sortOption == 'Z to A') {
          filteredHistory.sort((a, b) {
            String nameA = _customBatchNames[a['batch'].toString()] ?? "Batch #${a['batch']}";
            String nameB = _customBatchNames[b['batch'].toString()] ?? "Batch #${b['batch']}";
            return nameB.toLowerCase().compareTo(nameA.toLowerCase());
          });
        }
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("History Logs", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.calendar_month, color: Theme.of(context).colorScheme.primary),
                        onPressed: () => _selectDate(context),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _sortOption,
                        icon: const Icon(Icons.sort),
                        underline: Container(height: 2, color: Theme.of(context).colorScheme.primary),
                        onChanged: (String? newValue) {
                          setState(() { _sortOption = newValue!; });
                        },
                        items: <String>['Newest First', 'Oldest First', 'A to Z', 'Z to A']
                            .map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(value: value, child: Text(value));
                        }).toList(),
                      ),
                    ],
                  ),
                ],
              ),
              if (_selectedDateString != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Chip(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    label: Text("Filtering by: $_selectedDateString"),
                    deleteIcon: const Icon(Icons.cancel),
                    onDeleted: () { setState(() { _selectedDateString = null; }); },
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshHistory,
                  child: filteredHistory.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: MediaQuery.of(context).size.height * 0.5,
                            child: const Center(child: Text("No batches synced to Firestore.")),
                          ),
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: filteredHistory.length,
                          itemBuilder: (context, index) {
                            var batch = filteredHistory[index];
                            String batchId = batch['batch'].toString();
                            String displayName = _customBatchNames[batchId] ?? "Batch #$batchId";
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              elevation: 2,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                  child: const Icon(Icons.egg, color: Colors.teal),
                                ),
                                title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text("Date: ${batch['date'] ?? 'Unknown'} at ${batch['time'] ?? 'Unknown'}"),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.grey),
                                      onPressed: () => _renameBatch(batchId, displayName),
                                    ),
                                    const Icon(Icons.chevron_right, color: Colors.grey),
                                  ],
                                ),
                                onTap: () => _showBatchDetails(batch, displayName),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  void _renameBatch(String batchId, String currentName) {
    TextEditingController renameController = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Rename Batch"),
          content: TextField(controller: renameController, decoration: const InputDecoration(hintText: "Enter custom name")),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _customBatchNames[batchId] = renameController.text;
                  _saveBatchNames();
                });
                Navigator.pop(context);
              },
              child: const Text("SAVE"),
            ),
          ],
        );
      },
    );
  }
  void _showBatchDetails(Map<String, dynamic> batch, String displayName) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.analytics, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(displayName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                          Text("${batch['date'] ?? 'Unknown'} • ${batch['time'] ?? 'Unknown'}", style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMiniDetailCounter("Grade A", "${batch['grade_a'] ?? 0}", Colors.green),
                      _buildMiniDetailCounter("Reject", "${batch['reject'] ?? 0}", Colors.orange),
                      _buildMiniDetailCounter("Rotten", "${batch['rotten'] ?? 0}", Colors.red),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text("Total Scanned: ${batch['total'] ?? 0}", textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.biotech, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "${batch['health_warning'] ?? 'No inference data recorded.'}",
                          style: TextStyle(fontStyle: FontStyle.italic, color: Theme.of(context).colorScheme.onSurface, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14)
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CLOSE", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                )
              ],
            ),
          ),
        );
      },
    );
  }
  Widget _buildMiniDetailCounter(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
      ],
    );
  }
  Widget _buildSettingsView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text("App Preferences", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: const Icon(Icons.dark_mode),
            title: const Text("Dark Mode"),
            trailing: Switch(
              value: themeNotifier.value == ThemeMode.dark,
              onChanged: (value) {
                themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                prefs.setBool('isDarkMode', value);
              },
            ),
          ),
        ),
        Card(
          child: const ListTile(
            leading: Icon(Icons.cloud_queue),
            title: Text("Connected Device ID"),
            subtitle: Text("quailguard_01"),
          ),
        ),
      ],
    );
  }
}