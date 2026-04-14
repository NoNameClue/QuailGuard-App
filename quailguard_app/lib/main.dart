import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(const QuailGuardApp());
}

class QuailGuardApp extends StatelessWidget {
  const QuailGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuailGuard Dashboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const MainLayoutScreen(),
    );
  }
}

class MainLayoutScreen extends StatefulWidget {
  const MainLayoutScreen({super.key});

  @override
  State<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends State<MainLayoutScreen> {
  // THE PERMANENT RASPBERRY PI HOTSPOT IP
  final String apiUrl = 'http://10.42.0.1:5000/api/status';

  int _selectedIndex = 0;
  Timer? _timer;
  
  // State for sorting, renaming, and DATE FILTERING
  String _sortOption = 'Newest First'; 
  String? _selectedDateString; // Stores the picked date (YYYY-MM-DD)
  final Map<String, String> _customBatchNames = {};

  Map<String, dynamic> systemData = {
    "status": "CONNECTING...",
    "grade_a": 0,
    "reject": 0,
    "rotten": 0,
    "health_warning": "Establishing connection to QuailGuard...",
    "history": []
  };

  @override
  void initState() {
    super.initState();
    fetchData();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) => fetchData());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> fetchData() async {
    try {
      final response = await http.get(Uri.parse(apiUrl)).timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        setState(() {
          systemData = json.decode(response.body);
        });
      } else {
        setOffline();
      }
    } catch (e) {
      setOffline();
    }
  }

  void setOffline() {
    setState(() {
      systemData['status'] = "OFFLINE";
    });
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    Navigator.pop(context);
  }

  // Action: Open the Calendar Picker
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024), // Can go back to 2024
      lastDate: DateTime.now(),  // Cannot pick future dates
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).colorScheme.primary, 
              onPrimary: Colors.white, 
              onSurface: Colors.black, 
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        // Format the picked date into YYYY-MM-DD to match the Pi's JSON output
        _selectedDateString = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildDashboardView(),
      _buildHistoryView(),
      _buildSystemInfoView(),
    ];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('QuailGuard AI', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.2)),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(
              Icons.circle,
              size: 14,
              color: systemData['status'] == "OFFLINE" ? Colors.redAccent : Colors.greenAccent,
            ),
          )
        ],
      ),
      drawer: _buildModernDrawer(),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
    );
  }

  // ==========================================
  // UI COMPONENT: DRAWER
  // ==========================================
  Widget _buildModernDrawer() {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              image: const DecorationImage(
                image: NetworkImage("https://www.transparenttextures.com/patterns/cubes.png"),
                fit: BoxFit.cover,
                opacity: 0.1,
              ),
            ),
            accountName: const Text("QuailGuard System", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            accountEmail: const Text("Automated Sorter & Grader"),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.egg_alt, size: 40, color: Theme.of(context).colorScheme.primary),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard_rounded),
            title: const Text('Live Dashboard'),
            selected: _selectedIndex == 0,
            selectedColor: Theme.of(context).colorScheme.primary,
            onTap: () => _onItemTapped(0),
          ),
          ListTile(
            leading: const Icon(Icons.history_rounded),
            title: const Text('Batch History'),
            selected: _selectedIndex == 1,
            selectedColor: Theme.of(context).colorScheme.primary,
            onTap: () => _onItemTapped(1),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings_applications),
            title: const Text('System Info'),
            selected: _selectedIndex == 2,
            selectedColor: Theme.of(context).colorScheme.primary,
            onTap: () => _onItemTapped(2),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PAGE 1: LIVE DASHBOARD
  // ==========================================
  Widget _buildDashboardView() {
    Color statusColor = Colors.red;
    if (systemData['status'] == "RUNNING") statusColor = Colors.blue;
    if (systemData['status'] == "READY") statusColor = Colors.green;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor.withOpacity(0.8), statusColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: statusColor.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                const Icon(Icons.memory, color: Colors.white, size: 32),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("MACHINE STATUS", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                    Text(systemData['status'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text("LIVE BATCH DATA", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildModernCounter("Grade A", systemData['grade_a'].toString(), Colors.green, Icons.check_circle),
              const SizedBox(width: 12),
              _buildModernCounter("Reject", systemData['reject'].toString(), Colors.orange, Icons.warning_rounded),
              const SizedBox(width: 12),
              _buildModernCounter("Rotten", systemData['rotten'].toString(), Colors.red, Icons.cancel),
            ],
          ),
          const SizedBox(height: 24),
          const Text("AI INFERENCE", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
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
                      const Text("Avian Health Analysis", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(systemData['health_warning'], style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.4)),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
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

  // ==========================================
  // PAGE 2: BATCH HISTORY (WITH DATE PICKER)
  // ==========================================
  Widget _buildHistoryView() {
    // 1. Extract raw history
    List<dynamic> rawHistory = systemData['history'] ?? [];
    List<Map<String, dynamic>> filteredHistory = [];

    // 2. Filter logic (Only keep items matching the selected date)
    for (var item in rawHistory) {
      if (_selectedDateString == null || item['date'] == _selectedDateString) {
        filteredHistory.add(Map<String, dynamic>.from(item));
      }
    }

    // 3. Sorting Logic
    if (_sortOption == 'Newest First') {
      filteredHistory.sort((a, b) => (b['date'] ?? '').compareTo(a['date'] ?? ''));
    } else if (_sortOption == 'Oldest First') {
      filteredHistory.sort((a, b) => (a['date'] ?? '').compareTo(b['date'] ?? ''));
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Title, Date Picker, and Dropdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("History Logs", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Row(
                children: [
                  // Calendar Picker Button
                  IconButton(
                    icon: Icon(Icons.calendar_month, color: Theme.of(context).colorScheme.primary),
                    tooltip: "Pick a Date",
                    onPressed: () => _selectDate(context),
                  ),
                  const SizedBox(width: 8),
                  // Dropdown Sorter
                  DropdownButton<String>(
                    value: _sortOption,
                    icon: const Icon(Icons.sort),
                    underline: Container(height: 2, color: Theme.of(context).colorScheme.primary),
                    onChanged: (String? newValue) {
                      setState(() {
                        _sortOption = newValue!;
                      });
                    },
                    items: <String>['Newest First', 'Oldest First']
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value));
                    }).toList(),
                  ),
                ],
              ),
            ],
          ),

          // Show Active Date Filter Chip
          if (_selectedDateString != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Chip(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                label: Text("Filtering by: $_selectedDateString", style: const TextStyle(fontWeight: FontWeight.bold)),
                deleteIcon: const Icon(Icons.cancel),
                onDeleted: () {
                  setState(() {
                    _selectedDateString = null; // Clear the filter
                  });
                },
              ),
            ),
          
          const SizedBox(height: 8),
          
          // History List
          Expanded(
            child: filteredHistory.isEmpty 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text(
                        _selectedDateString == null 
                          ? "No batches recorded yet." 
                          : "No batches found for $_selectedDateString.",
                        style: TextStyle(color: Colors.grey.shade600),
                      )
                    ],
                  )
                )
              : ListView.builder(
              itemCount: filteredHistory.length,
              itemBuilder: (context, index) {
                var batch = filteredHistory[index];
                String batchId = batch['batch'].toString();
                
                String displayName = _customBatchNames[batchId] ?? "Batch #$batchId";

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.egg, color: Colors.teal),
                    ),
                    title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text("Date: ${batch['date'] ?? 'Unknown'}"),
                    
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
        ],
      ),
    );
  }

  // Action: Rename Batch Dialog
  void _renameBatch(String batchId, String currentName) {
    TextEditingController renameController = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Rename Batch"),
          content: TextField(
            controller: renameController,
            decoration: const InputDecoration(hintText: "Enter custom name (e.g., Farm A Run)"),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _customBatchNames[batchId] = renameController.text;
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

  // Action: Show Detailed Batch Info Modal
  void _showBatchDetails(Map<String, dynamic> batch, String displayName) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text("Recorded: ${batch['date'] ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Divider(),
              _buildInfoRow("Total Scanned", "${batch['total'] ?? 0}"),
              _buildInfoRow("Grade A", "${batch['grade_a'] ?? 0}"),
              _buildInfoRow("Rejected", "${batch['reject'] ?? 0}"),
              _buildInfoRow("Rotten", "${batch['rotten'] ?? 0}"),
              const Divider(),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.biotech, size: 16, color: Colors.grey),
                  SizedBox(width: 8),
                  Text("AI Health Inference:", style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                batch['health_warning'] ?? "No inference data recorded for this batch.", 
                style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CLOSE"),
            ),
          ],
        );
      },
    );
  }

  // ==========================================
  // PAGE 3: SYSTEM INFO
  // ==========================================
  Widget _buildSystemInfoView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.precision_manufacturing, size: 80, color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 24),
            const Text("QuailGuard AI", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text("Fully Automated Quail Egg Grading Machine", style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  _buildInfoRow("Hardware", "Raspberry Pi 3B"),
                  const Divider(),
                  _buildInfoRow("Connection", "Local Subnet (10.42.0.1)"),
                  const Divider(),
                  _buildInfoRow("AI Model", "Computer Vision (OpenCV)"),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}