
import 'package:flutter/material.dart';
import 'database_helper.dart';

void main() {
  runApp(const FitTrackApp());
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

// Reusable summary card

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

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        Text(
          'Welcome back!',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8),
        Text('Here is your daily fitness summary.'),
        SizedBox(height: 20),
        SummaryCard(
          title: 'Steps',
          value: '0 / 10000',
          icon: Icons.directions_walk,
        ),
        SummaryCard(
          title: 'Water',
          value: '0 / 2500 ml',
          icon: Icons.water_drop,
        ),
        SummaryCard(
          title: 'Calories',
          value: '0 / 500 kcal',
          icon: Icons.local_fire_department,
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
  final List<Map<String, dynamic>> activities = [];

  @override
  void initState() {
    super.initState();
    loadActivities();
  }

  Future<void> loadActivities() async {
    final data = await DatabaseHelper.instance.getActivities();

    if (!mounted) return;

    setState(() {
      activities.clear();
      activities.addAll(data);
    });
  }

  Future<void> showActivityDialog({int? index}) async {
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
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final duration = int.tryParse(durationController.text);

                if (name.isEmpty || duration == null || duration <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a name and a valid duration.',
                      ),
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
      body: activities.isEmpty
          ? const Center(
        child: Text('No activities added yet.'),
      )
          : ListView.builder(
        itemCount: activities.length,
        itemBuilder: (context, index) {
          final activity = activities[index];

          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(
              leading: const Icon(Icons.directions_walk),
              title: Text(activity['name']),
              subtitle: Text('${activity['duration']} minutes'),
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
                    onPressed: () {
                      deleteActivity(index);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showActivityDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Water tracker screen

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  final List<Map<String, dynamic>> waterEntries = [];

  @override
  void initState() {
    super.initState();
    loadWaterEntries();
  }

  Future<void> loadWaterEntries() async {
    final data = await DatabaseHelper.instance.getWaterEntries();

    if (!mounted) return;

    setState(() {
      waterEntries.clear();
      waterEntries.addAll(data);
    });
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

  @override
  Widget build(BuildContext context) {
    double progress = (totalWater / 2500).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$totalWater / 2500 ml',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 15),
          LinearProgressIndicator(value: progress),
          const SizedBox(height: 20),
          const Text(
            'Add water',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => addWater(250),
                  child: const Text('+ 250 ml'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => addWater(500),
                  child: const Text('+ 500 ml'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Water History',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: waterEntries.isEmpty
                ? const Center(
              child: Text('No water entries yet.'),
            )
                : ListView.builder(
              itemCount: waterEntries.length,
              itemBuilder: (context, index) {
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.water_drop,
                      color: Colors.blue,
                    ),
                    title: Text(
                      '${waterEntries[index]['amount']} ml',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () {
                        deleteWater(index);
                      },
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

// Meal tracker screen

class MealsScreen extends StatefulWidget {
  const MealsScreen({super.key});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  final List<Map<String, dynamic>> meals = [];

  @override
  void initState() {
    super.initState();
    loadMeals();
  }

  Future<void> loadMeals() async {
    final data = await DatabaseHelper.instance.getMeals();

    if (!mounted) return;

    setState(() {
      meals.clear();
      meals.addAll(data);
    });
  }

  int get totalCalories {
    return meals.fold(
      0,
          (total, meal) => total + (meal['calories'] as int),
    );
  }

  Future<void> showMealDialog({int? index}) async {
    final nameController = TextEditingController(
      text: index == null ? '' : meals[index]['name'],
    );

    final caloriesController = TextEditingController(
      text: index == null
          ? ''
          : meals[index]['calories'].toString(),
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
                decoration: const InputDecoration(
                  labelText: 'Meal name',
                ),
              ),
              TextField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Calories (kcal)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final calories = int.tryParse(caloriesController.text);

                if (name.isEmpty || calories == null || calories <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a meal name and valid calories.',
                      ),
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
    double progress = (totalCalories / 500).clamp(0.0, 1.0);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$totalCalories / 500 kcal',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 15),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 20),
            const Text(
              'Meal History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Expanded(
              child: meals.isEmpty
                  ? const Center(
                child: Text('No meals added yet.'),
              )
                  : ListView.builder(
                itemCount: meals.length,
                itemBuilder: (context, index) {
                  final meal = meals[index];

                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.restaurant),
                      title: Text(meal['name']),
                      subtitle: Text('${meal['calories']} kcal'),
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
                            onPressed: () {
                              deleteMeal(index);
                            },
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
      final activities =
      await DatabaseHelper.instance.getActivities();

      final waterEntries =
      await DatabaseHelper.instance.getWaterEntries();

      final meals =
      await DatabaseHelper.instance.getMeals();

      if (!mounted) return;

      setState(() {
        totalActivities = activities.length;

        totalMinutes = activities.fold(
          0,
              (total, activity) =>
          total + (activity['duration'] as int),
        );

        totalWater = waterEntries.fold(
          0,
              (total, entry) =>
          total + (entry['amount'] as int),
        );

        totalCalories = meals.fold(
          0,
              (total, meal) =>
          total + (meal['calories'] as int),
        );

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load progress.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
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
          const SizedBox(height: 8),
          const Text(
            'Here is a summary of your recorded activities.',
          ),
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
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Appearance',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          RadioListTile<ThemeMode>(
            title: const Text('System Default'),
            value: ThemeMode.system,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) {
                onThemeChanged(value);
              }
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Light Mode'),
            value: ThemeMode.light,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) {
                onThemeChanged(value);
              }
            },
          ),
          RadioListTile<ThemeMode>(
            title: const Text('Dark Mode'),
            value: ThemeMode.dark,
            groupValue: themeMode,
            onChanged: (value) {
              if (value != null) {
                onThemeChanged(value);
              }
            },
          ),
        ],
      ),
    );
  }
}
