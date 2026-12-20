import 'package:in_app_notification/in_app_notification.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'database_helper.dart';
import 'sync_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  try {
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e) {
    debugPrint('Firebase sign-in unavailable: $e');
  }

  SyncService.instance.startListeningForConnectivity();

  await SyncService.instance.syncPendingChanges();

  runApp(const FitTrackerApp());
}

// In-app notification
void showCrudNotification(BuildContext context, String message) {
  final isError =
      message.toLowerCase().contains('unable') ||
      message.toLowerCase().contains('valid');

  InAppNotification.show(
    context: context,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isError ? Colors.red.shade700 : Colors.green.shade700,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// Main application

class FitTrackerApp extends StatefulWidget {
  const FitTrackerApp({super.key});

  @override
  State<FitTrackerApp> createState() => _FitTrackerAppState();
}

class _FitTrackerAppState extends State<FitTrackerApp> {
  ThemeMode themeMode = ThemeMode.system;

  void changeTheme(ThemeMode value) {
    setState(() {
      themeMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return InAppNotification(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FitTracker',
        themeMode: themeMode,
        theme: ThemeData(
          brightness: Brightness.light,
          colorSchemeSeed: Colors.green,
          scaffoldBackgroundColor: const Color(0xFFF5F7F2),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          colorSchemeSeed: Colors.green,
          useMaterial3: true,
        ),
        home: MainScreen(themeMode: themeMode, onThemeChanged: changeTheme),
      ),
    );
  }
}

// Main navigation

class MainScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final Function(ThemeMode) onThemeChanged;

  const MainScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;

  // Keys used to refresh Dashboard and Progress
  final dashboardKey = GlobalKey<_DashboardScreenState>();
  final progressKey = GlobalKey<_ProgressScreenState>();

  late final List<Widget> screens;

  @override
  void initState() {
    super.initState();

    screens = [
      DashboardScreen(key: dashboardKey),
      const ActivitiesScreen(),
      const WaterScreen(),
      const MealsScreen(),
      ProgressScreen(key: progressKey),
    ];
  }

  final List<String> titles = [
    'FitTracker',
    'Activities',
    'Water Tracker',
    'Meal Tracker',
    'Progress',
  ];

  void openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          themeMode: widget.themeMode,
          onThemeChanged: widget.onThemeChanged,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });

          if (index == 0) {
            dashboardKey.currentState?.loadDashboard();
          } else if (index == 4) {
            progressKey.currentState?.loadProgress();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_walk_outlined),
            selectedIcon: Icon(Icons.directions_walk),
            label: 'Activities',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop),
            label: 'Water',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant),
            label: 'Meals',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            label: 'Progress',
          ),
        ],
      ),
    );
  }
}

// Date selection

class DateSelector extends StatelessWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateChanged;

  const DateSelector({
    super.key,
    required this.selectedDate,
    required this.onDateChanged,
  });

  Future<void> selectDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      onDateChanged(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.calendar_month, color: Colors.green),
        title: const Text('Selected date'),
        subtitle: Text(formatDate(selectedDate)),
        trailing: const Icon(Icons.edit_calendar),
        onTap: () => selectDate(context),
      ),
    );
  }
}

String formatDate(DateTime date) {
  return '${date.day}/${date.month}/${date.year}';
}

String formatDateTime(dynamic value) {
  if (value == null || value.toString().isEmpty) {
    return 'Date unavailable';
  }

  final date = DateTime.tryParse(value.toString());

  if (date == null) {
    return 'Date unavailable';
  }

  return '${formatDate(date)} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

bool isToday(DateTime date) {
  final now = DateTime.now();

  return date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;
}

// Dashboard

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime selectedDate = DateTime.now();

  List<Map<String, dynamic>> activities = [];

  int totalWater = 0;
  int totalCalories = 0;
  int totalMinutes = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      isLoading = true;
    });

    try {
      final activityData = await DatabaseHelper.instance.getActivitiesForDate(
        selectedDate,
      );

      final waterData = await DatabaseHelper.instance.getWaterForDate(
        selectedDate,
      );

      final mealData = await DatabaseHelper.instance.getMealsForDate(
        selectedDate,
      );

      int water = 0;
      int calories = 0;
      int minutes = 0;

      for (var entry in waterData) {
        water += entry['amount'] as int;
      }

      for (var meal in mealData) {
        calories += meal['calories'] as int;
      }

      for (var activity in activityData) {
        minutes += activity['duration'] as int;
      }

      if (!mounted) return;

      setState(() {
        activities = activityData;
        totalWater = water;
        totalCalories = calories;
        totalMinutes = minutes;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showCrudNotification(context, 'Unable to load dashboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final waterProgress = (totalWater / 2500).clamp(0.0, 1.0);
    final calorieProgress = (totalCalories / 500).clamp(0.0, 1.0);

    int maxMinutes = 1;

    for (var activity in activities) {
      final duration = activity['duration'] as int;

      if (duration > maxMinutes) {
        maxMinutes = duration;
      }
    }

    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Welcome back!',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('Here is your fitness summary.'),
          const SizedBox(height: 16),
          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: (date) {
              setState(() {
                selectedDate = date;
              });
              loadDashboard();
            },
          ),
          const SizedBox(height: 20),
          Text(
            'Your overview',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              DashboardCard(
                title: 'Activities',
                value: '${activities.length}',
                subtitle: 'Recorded',
                icon: Icons.directions_walk,
                color: Colors.green,
              ),
              DashboardCard(
                title: 'Exercise',
                value: '$totalMinutes min',
                subtitle: 'Total duration',
                icon: Icons.timer,
                color: Colors.orange,
              ),
              DashboardCard(
                title: 'Water',
                value: '$totalWater ml',
                subtitle: 'Goal: 2500 ml',
                icon: Icons.water_drop,
                color: Colors.blue,
              ),
              DashboardCard(
                title: 'Calories',
                value: '$totalCalories kcal',
                subtitle: 'Goal: 500 kcal',
                icon: Icons.local_fire_department,
                color: Colors.deepOrange,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Daily goals',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  GoalRow(
                    title: 'Water intake',
                    value: '$totalWater / 2500 ml',
                    progress: waterProgress,
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 22),
                  GoalRow(
                    title: 'Meal calories',
                    value: '$totalCalories / 500 kcal',
                    progress: calorieProgress,
                    color: Colors.deepOrange,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Activity duration',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: activities.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('No activities recorded for this date.'),
                      ),
                    )
                  : Column(
                      children: activities.take(5).map((activity) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ActivityBar(
                            name: activity['name'].toString(),
                            minutes: activity['duration'] as int,
                            maxMinutes: maxMinutes,
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: loadDashboard,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Dashboard'),
          ),
        ],
      ),
    );
  }
}

class DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const DashboardCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class GoalRow extends StatelessWidget {
  final String title;
  final String value;
  final double progress;
  final Color color;

  const GoalRow({
    super.key,
    required this.title,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(value),
          ],
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: progress,
          minHeight: 9,
          borderRadius: BorderRadius.circular(10),
          color: color,
        ),
      ],
    );
  }
}

class ActivityBar extends StatelessWidget {
  final String name;
  final int minutes;
  final int maxMinutes;

  const ActivityBar({
    super.key,
    required this.name,
    required this.minutes,
    required this.maxMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
            Text('$minutes min'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: minutes / maxMinutes,
          minHeight: 9,
          borderRadius: BorderRadius.circular(10),
          color: Colors.green,
        ),
      ],
    );
  }
}

// Activities screen

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  DateTime selectedDate = DateTime.now();
  List<Map<String, dynamic>> activities = [];

  @override
  void initState() {
    super.initState();
    loadActivities();
  }

  Future<void> loadActivities() async {
    try {
      final data = await DatabaseHelper.instance.getActivitiesForDate(
        selectedDate,
      );

      if (!mounted) return;

      setState(() {
        activities = data;
      });
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to load activities.');
    }
  }

  Future<void> showActivityDialog({int? index}) async {
    final activity = index == null ? null : activities[index];

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => ActivityEntryDialog(
        activityName: activity?['name']?.toString() ?? '',
        duration: activity?['duration']?.toString() ?? '',
        isEditing: index != null,
      ),
    );

    if (result == null || !mounted) return;

    try {
      if (index == null) {
        await DatabaseHelper.instance.insertActivity(result);
      } else {
        await DatabaseHelper.instance.updateActivity(
          activity!['id'] as int,
          result,
        );
      }

      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadActivities();

      if (!mounted) return;

      final name = result['name'];
      final duration = result['duration'];

      showCrudNotification(
        context,
        index == null
            ? 'Activity added successfully!\n$name • $duration minutes'
            : 'Activity updated successfully!\n$name • $duration minutes',
      );
    } catch (e) {
      debugPrint('Activity save error: $e');

      if (!mounted) return;

      showCrudNotification(context, 'Unable to save activity.');
    }
  }

  Future<void> deleteActivity(int index) async {
    try {
      final activity = activities[index];
      final id = activity['id'] as int;
      final name = activity['name'];
      final duration = activity['duration'];

      await DatabaseHelper.instance.deleteActivity(id);
      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadActivities();

      if (!mounted) return;

      showCrudNotification(
        context,
        'Activity deleted successfully!\n$name • $duration minutes',
      );
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to delete activity.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: loadActivities,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Stay active!',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text('Keep track of the activities you complete.'),
            const SizedBox(height: 16),
            DateSelector(
              selectedDate: selectedDate,
              onDateChanged: (date) {
                setState(() {
                  selectedDate = date;
                });
                loadActivities();
              },
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.directions_walk,
                      color: Colors.green,
                      size: 36,
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${activities.length} activities recorded',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Your activities',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (activities.isEmpty)
              const EmptyMessage(
                icon: Icons.directions_walk,
                title: 'No activities yet',
                message: 'Add an activity to record it.',
              )
            else
              ...activities.asMap().entries.map((entry) {
                final index = entry.key;
                final activity = entry.value;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.directions_walk),
                    ),
                    title: Text(activity['name'].toString()),
                    subtitle: Text(
                      '${activity['duration']} minutes\n'
                      '${formatDateTime(activity['createdAt'])}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          showActivityDialog(index: index);
                        } else if (value == 'delete') {
                          deleteActivity(index);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: isToday(selectedDate)
          ? FloatingActionButton.extended(
              onPressed: () => showActivityDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add activity'),
            )
          : null,
    );
  }
}

// Activity dialog

class ActivityEntryDialog extends StatefulWidget {
  final String activityName;
  final String duration;
  final bool isEditing;

  const ActivityEntryDialog({
    super.key,
    required this.activityName,
    required this.duration,
    required this.isEditing,
  });

  @override
  State<ActivityEntryDialog> createState() => _ActivityEntryDialogState();
}

class _ActivityEntryDialogState extends State<ActivityEntryDialog> {
  late final TextEditingController nameController;
  late final TextEditingController durationController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.activityName);
    durationController = TextEditingController(text: widget.duration);
  }

  @override
  void dispose() {
    nameController.dispose();
    durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Activity' : 'Add Activity'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Activity name',
                prefixIcon: Icon(Icons.directions_walk),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Duration (minutes)',
                prefixIcon: Icon(Icons.timer),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = nameController.text.trim();
            final duration = int.tryParse(durationController.text.trim());

            if (name.isEmpty || duration == null || duration <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter a name and valid duration.'),
                ),
              );
              return;
            }

            Navigator.pop(context, {'name': name, 'duration': duration});
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// Water tracker

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class WaterEditDialog extends StatefulWidget {
  final String initialAmount;

  const WaterEditDialog({super.key, required this.initialAmount});

  @override
  State<WaterEditDialog> createState() => _WaterEditDialogState();
}

class _WaterEditDialogState extends State<WaterEditDialog> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialAmount);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void save() {
    final amount = int.tryParse(controller.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid water amount.')),
      );
      return;
    }

    Navigator.pop(context, amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update Water Entry'),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Water amount (ml)',
          prefixIcon: Icon(Icons.water_drop),
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: save, child: const Text('Save')),
      ],
    );
  }
}

class _WaterScreenState extends State<WaterScreen> {
  DateTime selectedDate = DateTime.now();

  List<Map<String, dynamic>> waterEntries = [];

  final TextEditingController waterController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadWaterEntries();
  }

  Future<void> loadWaterEntries() async {
    try {
      final data = await DatabaseHelper.instance.getWaterForDate(selectedDate);

      if (!mounted) return;

      setState(() {
        waterEntries = data;
      });
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to load water entries.');
    }
  }

  int get totalWater {
    int total = 0;

    for (var entry in waterEntries) {
      total += entry['amount'] as int;
    }

    return total;
  }

  Future<void> saveWater() async {
    final amount = int.tryParse(waterController.text.trim());

    if (amount == null || amount <= 0) {
      showCrudNotification(context, 'Please enter a valid water amount.');
      return;
    }

    try {
      await DatabaseHelper.instance.insertWater(amount);
      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      waterController.clear();
      await loadWaterEntries();

      if (!mounted) return;

      showCrudNotification(
        context,
        'Water entry added successfully!\n$amount ml recorded',
      );
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to save water entry.');
    }
  }

  Future<void> updateWater(int index) async {
    final water = waterEntries[index];

    final newAmount = await showDialog<int>(
      context: context,
      builder: (context) =>
          WaterEditDialog(initialAmount: water['amount'].toString()),
    );

    if (!mounted || newAmount == null) return;

    try {
      final id = water['id'] as int;

      await DatabaseHelper.instance.updateWater(id, {
        'amount': newAmount,
        'createdAt': water['createdAt'],
      });

      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadWaterEntries();

      if (!mounted) return;

      showCrudNotification(context, 'Water entry updated.');
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to update water entry.');
    }
  }

  Future<void> deleteWater(int index) async {
    try {
      final water = waterEntries[index];
      final id = water['id'] as int;
      final amount = water['amount'];

      await DatabaseHelper.instance.deleteWater(id);
      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadWaterEntries();

      if (!mounted) return;

      showCrudNotification(
        context,
        'Water entry deleted successfully!\n$amount ml removed',
      );
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to delete water entry.');
    }
  }

  @override
  void dispose() {
    waterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (totalWater / 2500).clamp(0.0, 1.0);

    return RefreshIndicator(
      onRefresh: loadWaterEntries,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Stay hydrated!',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('Record the water you drink during the day.'),
          const SizedBox(height: 16),
          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: (date) {
              setState(() {
                selectedDate = date;
              });
              loadWaterEntries();
            },
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(Icons.water_drop, color: Colors.blue, size: 48),
                const SizedBox(height: 12),
                Text(
                  '$totalWater ml',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const Text(
                  'of 2500 ml daily goal',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 20),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 12,
                  color: Colors.blue,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 10),
                Text(
                  '${(progress * 100).round()}% of your goal',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Add water manually',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: waterController,
            keyboardType: TextInputType.number,
            enabled: isToday(selectedDate),
            decoration: const InputDecoration(
              labelText: 'Enter water amount (ml)',
              prefixIcon: Icon(Icons.water_drop),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: isToday(selectedDate) ? saveWater : null,
              icon: const Icon(Icons.add),
              label: const Text('Add Water'),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Water history',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (waterEntries.isEmpty)
            const EmptyMessage(
              icon: Icons.water_drop_outlined,
              title: 'No water entries yet',
              message: 'Enter an amount above to record your water.',
            )
          else
            ...waterEntries.asMap().entries.map((entry) {
              final index = entry.key;
              final water = entry.value;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.water_drop)),
                  title: Text('${water['amount']} ml'),
                  subtitle: Text(formatDateTime(water['createdAt'])),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => updateWater(index),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => deleteWater(index),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// Meal tracker

class MealsScreen extends StatefulWidget {
  const MealsScreen({super.key});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  DateTime selectedDate = DateTime.now();

  List<Map<String, dynamic>> meals = [];

  @override
  void initState() {
    super.initState();
    loadMeals();
  }

  Future<void> loadMeals() async {
    try {
      final data = await DatabaseHelper.instance.getMealsForDate(selectedDate);

      if (!mounted) return;

      setState(() {
        meals = data;
      });
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to load meals.');
    }
  }

  int get totalCalories {
    int total = 0;

    for (var meal in meals) {
      total += meal['calories'] as int;
    }

    return total;
  }

  Future<void> showMealDialog({int? index}) async {
    final meal = index == null ? null : meals[index];

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => MealEntryDialog(
        mealName: meal?['name']?.toString() ?? '',
        calories: meal?['calories']?.toString() ?? '',
        isEditing: index != null,
      ),
    );

    if (result == null || !mounted) return;

    try {
      if (index == null) {
        await DatabaseHelper.instance.insertMeal(result);
      } else {
        await DatabaseHelper.instance.updateMeal(meal!['id'] as int, result);
      }

      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadMeals();

      if (!mounted) return;

      final name = result['name'];
      final calories = result['calories'];

      showCrudNotification(
        context,
        index == null
            ? 'Meal added successfully!\n$name • $calories kcal'
            : 'Meal updated successfully!\n$name • $calories kcal',
      );
    } catch (e) {
      debugPrint('Meal save error: $e');

      if (!mounted) return;

      showCrudNotification(context, 'Unable to save meal.');
    }
  }

  Future<void> deleteMeal(int index) async {
    try {
      final meal = meals[index];
      final id = meal['id'] as int;
      final name = meal['name'];
      final calories = meal['calories'];

      await DatabaseHelper.instance.deleteMeal(id);
      await SyncService.instance.syncPendingChanges();

      if (!mounted) return;

      await loadMeals();

      if (!mounted) return;

      showCrudNotification(
        context,
        'Meal deleted successfully!\n$name • $calories kcal',
      );
    } catch (e) {
      if (!mounted) return;

      showCrudNotification(context, 'Unable to delete meal.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (totalCalories / 500).clamp(0.0, 1.0);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: loadMeals,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Meal tracker',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text('Keep a record of the meals you add.'),
            const SizedBox(height: 16),
            DateSelector(
              selectedDate: selectedDate,
              onDateChanged: (date) {
                setState(() {
                  selectedDate = date;
                });
                loadMeals();
              },
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.deepOrange,
                      size: 38,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$totalCalories kcal',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.deepOrange,
                            ),
                          ),
                          const Text('Total recorded calories'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Calorie goal',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text('$totalCalories / 500 kcal'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      color: Colors.deepOrange,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Your meals',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (meals.isEmpty)
              const EmptyMessage(
                icon: Icons.restaurant,
                title: 'No meals added yet',
                message: 'Add a meal to record it.',
              )
            else
              ...meals.asMap().entries.map((entry) {
                final index = entry.key;
                final meal = entry.value;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.restaurant)),
                    title: Text(meal['name'].toString()),
                    subtitle: Text(
                      '${meal['calories']} kcal\n'
                      '${formatDateTime(meal['createdAt'])}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          showMealDialog(index: index);
                        } else if (value == 'delete') {
                          deleteMeal(index);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: isToday(selectedDate)
          ? FloatingActionButton.extended(
              onPressed: () => showMealDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add meal'),
            )
          : null,
    );
  }
}

// Meal dialog

class MealEntryDialog extends StatefulWidget {
  final String mealName;
  final String calories;
  final bool isEditing;

  const MealEntryDialog({
    super.key,
    required this.mealName,
    required this.calories,
    required this.isEditing,
  });

  @override
  State<MealEntryDialog> createState() => _MealEntryDialogState();
}

class _MealEntryDialogState extends State<MealEntryDialog> {
  late final TextEditingController nameController;
  late final TextEditingController caloriesController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.mealName);
    caloriesController = TextEditingController(text: widget.calories);
  }

  @override
  void dispose() {
    nameController.dispose();
    caloriesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Meal' : 'Add Meal'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Meal name',
                prefixIcon: Icon(Icons.restaurant),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: caloriesController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Calories',
                prefixIcon: Icon(Icons.local_fire_department),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final name = nameController.text.trim();
            final calories = int.tryParse(caloriesController.text.trim());

            if (name.isEmpty || calories == null || calories <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Enter a meal name and valid calories.'),
                ),
              );
              return;
            }

            Navigator.pop(context, {'name': name, 'calories': calories});
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// Progress screen

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  DateTime selectedDate = DateTime.now();

  int totalActivities = 0;
  int totalMinutes = 0;
  int totalWater = 0;
  int totalCalories = 0;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    setState(() {
      isLoading = true;
    });

    try {
      final activities = await DatabaseHelper.instance.getActivitiesForDate(
        selectedDate,
      );

      final waterEntries = await DatabaseHelper.instance.getWaterForDate(
        selectedDate,
      );

      final meals = await DatabaseHelper.instance.getMealsForDate(selectedDate);

      int minutes = 0;
      int water = 0;
      int calories = 0;

      for (var activity in activities) {
        minutes += activity['duration'] as int;
      }

      for (var entry in waterEntries) {
        water += entry['amount'] as int;
      }

      for (var meal in meals) {
        calories += meal['calories'] as int;
      }

      if (!mounted) return;

      setState(() {
        totalActivities = activities.length;
        totalMinutes = minutes;
        totalWater = water;
        totalCalories = calories;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showCrudNotification(context, 'Unable to load progress.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: loadProgress,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Your progress',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('A summary of your daily records.'),
          const SizedBox(height: 16),
          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: (date) {
              setState(() {
                selectedDate = date;
              });
              loadProgress();
            },
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events_outlined,
                  size: 42,
                  color: Colors.green,
                ),
                const SizedBox(height: 10),
                Text(
                  '$totalActivities activities',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const Text(
                  'Keep recording your progress!',
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your records',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ProgressCard(
            title: 'Exercise duration',
            value: '$totalMinutes minutes',
            icon: Icons.timer,
            color: Colors.orange,
          ),
          ProgressCard(
            title: 'Water consumed',
            value: '$totalWater ml',
            icon: Icons.water_drop,
            color: Colors.blue,
          ),
          ProgressCard(
            title: 'Meal calories',
            value: '$totalCalories kcal',
            icon: Icons.local_fire_department,
            color: Colors.deepOrange,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: loadProgress,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Progress'),
          ),
        ],
      ),
    );
  }
}

class ProgressCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const ProgressCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(25),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

// Empty list message

class EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        child: Column(
          children: [
            Icon(icon, size: 42, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// Settings screen

class SettingsScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final Function(ThemeMode) onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late ThemeMode selectedTheme;

  @override
  void initState() {
    super.initState();
    selectedTheme = widget.themeMode;
  }

  void changeTheme(ThemeMode value) {
    setState(() {
      selectedTheme = value;
    });

    widget.onThemeChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text('Choose how FitTracker looks on your device.'),
          const SizedBox(height: 16),
          Card(
            child: RadioGroup<ThemeMode>(
              groupValue: selectedTheme,
              onChanged: (ThemeMode? value) {
                if (value != null) {
                  changeTheme(value);
                }
              },
              child: Column(
                children: [
                  RadioListTile<ThemeMode>(
                    secondary: const Icon(Icons.brightness_auto),
                    title: const Text('System Default'),
                    subtitle: const Text('Follow device settings'),
                    value: ThemeMode.system,
                  ),
                  const Divider(height: 1),
                  RadioListTile<ThemeMode>(
                    secondary: const Icon(Icons.light_mode_outlined),
                    title: const Text('Light Mode'),
                    value: ThemeMode.light,
                  ),
                  const Divider(height: 1),
                  RadioListTile<ThemeMode>(
                    secondary: const Icon(Icons.dark_mode_outlined),
                    title: const Text('Dark Mode'),
                    value: ThemeMode.dark,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Card(
            child: ListTile(
              leading: Icon(Icons.fitness_center, color: Colors.green),
              title: Text('FitTracker'),
              subtitle: Text('Personal Fitness Tracking Application'),
            ),
          ),
        ],
      ),
    );
  }
}
