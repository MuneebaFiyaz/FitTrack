
import 'package:flutter/material.dart';
import 'database_helper.dart';

void main() {
  runApp(const FitTrackApp());
}

String formatDate(DateTime date) {
  return '${date.day}/${date.month}/${date.year}';
}

String formatDateTime(String value) {
  final date = DateTime.tryParse(value);

  if (date == null) return '';

  final hour = date.hour > 12 ? date.hour - 12 : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';

  return '${formatDate(date)} at $hour:$minute $period';
}

// Date selector used on the main screens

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
        title: const Text('Selected Date'),
        subtitle: Text(formatDate(selectedDate)),
        trailing: const Icon(Icons.arrow_drop_down),
        onTap: () => selectDate(context),
      ),
    );
  }
}

class FitTrackApp extends StatefulWidget {
  const FitTrackApp({super.key});

  @override
  State<FitTrackApp> createState() => _FitTrackAppState();
}

class _FitTrackAppState extends State<FitTrackApp> {
  ThemeMode themeMode = ThemeMode.system;

  void changeTheme(ThemeMode newTheme) {
    setState(() {
      themeMode = newTheme;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FitTrack',
      themeMode: themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: MainScreen(
        themeMode: themeMode,
        onThemeChanged: changeTheme,
      ),
    );
  }
}

// Main screen and navigation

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

  final List<Widget> screens = [
    const DashboardScreen(),
    const ActivitiesScreen(),
    const WaterScreen(),
    const MealsScreen(),
    const ProgressScreen(),
  ];

  final List<String> titles = [
    'FitTrack',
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
        title: Text(titles[selectedIndex]),
        actions: [
          IconButton(
            onPressed: openSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_walk),
            label: 'Activities',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop),
            label: 'Water',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant),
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

// Summary card

class SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const SummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, size: 35, color: Colors.green),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
    try {
      final activityData = await DatabaseHelper.instance
          .getActivitiesForDate(selectedDate);

      final waterData = await DatabaseHelper.instance
          .getWaterForDate(selectedDate);

      final mealData = await DatabaseHelper.instance
          .getMealsForDate(selectedDate);

      if (!mounted) return;

      setState(() {
        activities = activityData;

        totalWater = waterData.fold(
          0,
              (total, entry) => total + (entry['amount'] as int),
        );

        totalCalories = mealData.fold(
          0,
              (total, meal) => total + (meal['calories'] as int),
        );

        totalMinutes = activityData.fold(
          0,
              (total, activity) => total + (activity['duration'] as int),
        );

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load dashboard.')),
      );
    }
  }

  void changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
      isLoading = true;
    });

    loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final waterProgress = (totalWater / 2500).clamp(0.0, 1.0);
    final calorieProgress = (totalCalories / 500).clamp(0.0, 1.0);

    final maxMinutes = activities.isEmpty
        ? 1
        : activities
        .map((activity) => activity['duration'] as int)
        .reduce((a, b) => a > b ? a : b);

    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Welcome back!',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Here is your fitness summary.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 15),

          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: changeDate,
          ),

          const SizedBox(height: 15),
          Text(
            'Your overview',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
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
                subtitle: 'Completed',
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
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Water intake'),
                      Text('$totalWater / 2500 ml'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: waterProgress,
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Meal calories'),
                      Text('$totalCalories / 500 kcal'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: calorieProgress,
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.deepOrange,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Activity duration',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text('Time spent on your recorded activities.'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: activities.isEmpty
                  ? const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('Add an activity to see your chart.'),
                ),
              )
                  : Column(
                children: activities.take(5).map((activity) {
                  final duration = activity['duration'] as int;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ActivityBar(
                      name: activity['name'].toString(),
                      minutes: duration,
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
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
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
            Expanded(
              child: Text(name, overflow: TextOverflow.ellipsis),
            ),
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
    final data = await DatabaseHelper.instance
        .getActivitiesForDate(selectedDate);

    if (!mounted) return;

    setState(() {
      activities = data;
    });
  }

  void changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });

    loadActivities();
  }

  bool get isToday {
    final today = DateTime.now();

    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }

  Future<void> showActivityDialog({int? index}) async {
    if (!isToday && index == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only add activities for today.'),
        ),
      );
      return;
    }

    final nameController = TextEditingController(
      text: index == null ? '' : activities[index]['name'],
    );

    final durationController = TextEditingController(
      text: index == null
          ? ''
          : activities[index]['duration'].toString(),
    );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(index == null ? 'Add Activity' : 'Edit Activity'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Activity name',
                ),
              ),
              TextField(
                controller: durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (minutes)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final duration = int.tryParse(durationController.text);

                if (name.isEmpty || duration == null || duration <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a name and a valid duration.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, {
                  'name': name,
                  'duration': duration,
                });
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      if (index == null) {
        await DatabaseHelper.instance.insertActivity(result);
      } else {
        final id = activities[index]['id'] as int;
        await DatabaseHelper.instance.updateActivity(id, result);
      }

      await loadActivities();
    }

    nameController.dispose();
    durationController.dispose();
  }

  Future<void> deleteActivity(int index) async {
    final id = activities[index]['id'] as int;

    await DatabaseHelper.instance.deleteActivity(id);
    await loadActivities();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: DateSelector(
              selectedDate: selectedDate,
              onDateChanged: changeDate,
            ),
          ),
          Expanded(
            child: activities.isEmpty
                ? const Center(child: Text('No activities for this date.'))
                : ListView.builder(
              itemCount: activities.length,
              itemBuilder: (context, index) {
                final activity = activities[index];

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: ListTile(
                    leading: const Icon(Icons.directions_walk),
                    title: Text(activity['name']),
                    subtitle: Text(
                      '${activity['duration']} minutes\n'
                          '${formatDateTime(activity['createdAt'])}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            showActivityDialog(index: index);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          onPressed: () => deleteActivity(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showActivityDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Water tracker

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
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
    final data = await DatabaseHelper.instance
        .getWaterForDate(selectedDate);

    if (!mounted) return;

    setState(() {
      waterEntries = data;
    });
  }

  void changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });

    loadWaterEntries();
  }

  bool get isToday {
    final today = DateTime.now();

    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }

  int get totalWater {
    return waterEntries.fold(
      0,
          (total, entry) => total + (entry['amount'] as int),
    );
  }

  Future<void> addWater(int amount) async {
    await DatabaseHelper.instance.insertWater(amount);
    await loadWaterEntries();
  }

  Future<void> deleteWater(int index) async {
    final id = waterEntries[index]['id'] as int;

    await DatabaseHelper.instance.deleteWater(id);
    await loadWaterEntries();
  }

  Future<void> saveWater() async {
    if (!isToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only add water for today.'),
        ),
      );
      return;
    }

    final amount = int.tryParse(waterController.text.trim());

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid water amount.'),
        ),
      );
      return;
    }

    await addWater(amount);
    waterController.clear();
  }

  @override
  void dispose() {
    waterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (totalWater / 2500).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: changeDate,
          ),
          const SizedBox(height: 10),
          Text(
            '$totalWater / 2500 ml',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 15),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 20),
          const Text(
            'Add water',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: waterController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Enter water amount (ml)',
              prefixIcon: Icon(Icons.water_drop),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: saveWater,
              icon: const Icon(Icons.add),
              label: const Text('Add Water'),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Water History',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: waterEntries.isEmpty
                ? const Center(child: Text('No water entries for this date.'))
                : ListView.builder(
              itemCount: waterEntries.length,
              itemBuilder: (context, index) {
                final entry = waterEntries[index];

                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.water_drop,
                      color: Colors.blue,
                    ),
                    title: Text('${entry['amount']} ml'),
                    subtitle: Text(
                      formatDateTime(entry['createdAt']),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => deleteWater(index),
                    ),
                  ),
                );
              },
            ),
          ),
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
    final data = await DatabaseHelper.instance.getMealsForDate(selectedDate);

    if (!mounted) return;

    setState(() {
      meals = data;
    });
  }

  void changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });

    loadMeals();
  }

  bool get isToday {
    final today = DateTime.now();

    return selectedDate.year == today.year &&
        selectedDate.month == today.month &&
        selectedDate.day == today.day;
  }

  int get totalCalories {
    return meals.fold(
      0,
          (total, meal) => total + (meal['calories'] as int),
    );
  }

  Future<void> showMealDialog({int? index}) async {
    if (!isToday && index == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only add meals for today.'),
        ),
      );
      return;
    }

    final nameController = TextEditingController(
      text: index == null ? '' : meals[index]['name'],
    );

    final caloriesController = TextEditingController(
      text: index == null ? '' : meals[index]['calories'].toString(),
    );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(index == null ? 'Add Meal' : 'Edit Meal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Meal name'),
              ),
              TextField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Calories (kcal)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final calories = int.tryParse(caloriesController.text);

                if (name.isEmpty || calories == null || calories <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a meal name and valid calories.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, {
                  'name': name,
                  'calories': calories,
                });
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      if (index == null) {
        await DatabaseHelper.instance.insertMeal(result);
      } else {
        final id = meals[index]['id'] as int;
        await DatabaseHelper.instance.updateMeal(id, result);
      }

      await loadMeals();
    }

    nameController.dispose();
    caloriesController.dispose();
  }

  Future<void> deleteMeal(int index) async {
    final id = meals[index]['id'] as int;

    await DatabaseHelper.instance.deleteMeal(id);
    await loadMeals();
  }

  @override
  Widget build(BuildContext context) {
    final progress = (totalCalories / 500).clamp(0.0, 1.0);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DateSelector(
              selectedDate: selectedDate,
              onDateChanged: changeDate,
            ),
            const SizedBox(height: 10),
            Text(
              '$totalCalories / 500 kcal',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 20),
            const Text(
              'Meal History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Expanded(
              child: meals.isEmpty
                  ? const Center(child: Text('No meals for this date.'))
                  : ListView.builder(
                itemCount: meals.length,
                itemBuilder: (context, index) {
                  final meal = meals[index];

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.restaurant),
                      title: Text(meal['name']),
                      subtitle: Text(
                        '${meal['calories']} kcal\n'
                            '${formatDateTime(meal['createdAt'])}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              showMealDialog(index: index);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => deleteMeal(index),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showMealDialog(),
        child: const Icon(Icons.add),
      ),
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
      final activities = await DatabaseHelper.instance
          .getActivitiesForDate(selectedDate);

      final waterEntries = await DatabaseHelper.instance
          .getWaterForDate(selectedDate);

      final meals = await DatabaseHelper.instance
          .getMealsForDate(selectedDate);

      if (!mounted) return;

      setState(() {
        totalActivities = activities.length;

        totalMinutes = activities.fold(
          0,
              (total, activity) => total + (activity['duration'] as int),
        );

        totalWater = waterEntries.fold(
          0,
              (total, entry) => total + (entry['amount'] as int),
        );

        totalCalories = meals.fold(
          0,
              (total, meal) => total + (meal['calories'] as int),
        );

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load progress.')),
      );
    }
  }

  void changeDate(DateTime date) {
    setState(() {
      selectedDate = date;
    });

    loadProgress();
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
            'Your Progress',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          DateSelector(
            selectedDate: selectedDate,
            onDateChanged: changeDate,
          ),
          const SizedBox(height: 8),
          const Text('Your fitness summary for the selected date.'),
          const SizedBox(height: 20),
          SummaryCard(
            title: 'Activities Completed',
            value: totalActivities.toString(),
            icon: Icons.directions_walk,
          ),
          SummaryCard(
            title: 'Exercise Duration',
            value: '$totalMinutes minutes',
            icon: Icons.timer,
          ),
          SummaryCard(
            title: 'Water Consumed',
            value: '$totalWater ml',
            icon: Icons.water_drop,
          ),
          SummaryCard(
            title: 'Meal Calories',
            value: '$totalCalories kcal',
            icon: Icons.local_fire_department,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: loadProgress,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh Progress'),
          ),
        ],
      ),
    );
  }
}

// Settings screen

class SettingsScreen extends StatelessWidget {
  final ThemeMode themeMode;
  final Function(ThemeMode) onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Appearance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('System Default'),
            value: ThemeMode.system,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) onThemeChanged(value);
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Light Mode'),
            value: ThemeMode.light,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) onThemeChanged(value);
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark Mode'),
            value: ThemeMode.dark,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) onThemeChanged(value);
            },
          ),
        ],
      ),
    );
  }
}
