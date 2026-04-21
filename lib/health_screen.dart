import 'package:flutter/material.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:intl/intl.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  List<HealthDataPoint> healthDataList = [];
  bool isLoading = false;
  String statusMessage = '';

  // Health data types we want to fetch
  static final types = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.BASAL_ENERGY_BURNED,
    HealthDataType.SLEEP_IN_BED,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.WORKOUT,
    HealthDataType.DISTANCE_WALKING_RUNNING,
  ];

  // Permissions for reading health data
  static final permissions = [
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  @override
  void initState() {
    super.initState();
    _initializeHealth();
  }

  Future<void> _initializeHealth() async {
    setState(() {
      isLoading = true;
      statusMessage = 'Requesting permissions...';
    });

    // Request activity recognition permission
    await Permission.activityRecognition.request();
    await Permission.location.request();

    // Configure health package
    Health().configure(useHealthConnectIfAvailable: true);

    // Request health data permissions
    bool hasPermission = await Health().requestAuthorization(types, permissions: permissions);

    if (hasPermission) {
      await _fetchHealthData();
    } else {
      setState(() {
        statusMessage = 'Health permissions denied';
        isLoading = false;
      });
    }
  }

  Future<void> _fetchHealthData() async {
    setState(() {
      statusMessage = 'Fetching health data...';
    });

    try {
      // Get data for the last 7 days
      final now = DateTime.now();
      final lastWeek = now.subtract(const Duration(days: 7));

      List<HealthDataPoint> healthData = await Health().getHealthDataFromTypes(
        startTime: lastWeek,
        endTime: now,
        types: types,
      );

      // Filter duplicates
      healthData = Health().removeDuplicates(healthData);

      setState(() {
        healthDataList = healthData;
        statusMessage = 'Data loaded successfully';
        isLoading = false;
      });
    } catch (error) {
      setState(() {
        statusMessage = 'Error fetching data: $error';
        isLoading = false;
      });
    }
  }

  Map<String, List<HealthDataPoint>> _groupDataByDay() {
    Map<String, List<HealthDataPoint>> groupedData = {};

    for (var dataPoint in healthDataList) {
      String dayKey = DateFormat('yyyy-MM-dd').format(dataPoint.dateFrom);
      if (!groupedData.containsKey(dayKey)) {
        groupedData[dayKey] = [];
      }
      groupedData[dayKey]!.add(dataPoint);
    }

    return groupedData;
  }

  Widget _buildDayCard(String date, List<HealthDataPoint> dayData) {
    // Calculate daily totals
    double totalSteps = 0;
    double totalCalories = 0;
    double totalSleepHours = 0;
    double totalDistance = 0;
    int workoutCount = 0;

    for (var data in dayData) {
      switch (data.type) {
        case HealthDataType.STEPS:
          totalSteps += (data.value as NumericHealthValue).numericValue;
          break;
        case HealthDataType.ACTIVE_ENERGY_BURNED:
        case HealthDataType.BASAL_ENERGY_BURNED:
          totalCalories += (data.value as NumericHealthValue).numericValue;
          break;
        case HealthDataType.SLEEP_IN_BED:
        case HealthDataType.SLEEP_ASLEEP:
          totalSleepHours += (data.value as NumericHealthValue).numericValue / 60; // Convert minutes to hours
          break;
        case HealthDataType.DISTANCE_WALKING_RUNNING:
          totalDistance += (data.value as NumericHealthValue).numericValue;
          break;
        case HealthDataType.WORKOUT:
          workoutCount++;
          break;
        default:
          break;
      }
    }

    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('EEEE, MMM dd, yyyy').format(DateTime.parse(date)),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Steps',
                    '${totalSteps.toInt()}',
                    Icons.directions_walk,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricCard(
                    'Calories',
                    '${totalCalories.toInt()} kcal',
                    Icons.local_fire_department,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Sleep',
                    '${totalSleepHours.toStringAsFixed(1)}h',
                    Icons.bedtime,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricCard(
                    'Workouts',
                    '$workoutCount',
                    Icons.fitness_center,
                    Colors.green,
                  ),
                ),
              ],
            ),
            if (totalDistance > 0) ...[
              const SizedBox(height: 8),
              _buildMetricCard(
                'Distance',
                '${(totalDistance / 1000).toStringAsFixed(2)} km',
                Icons.route,
                Colors.red,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groupedData = _groupDataByDay();
    final sortedDates = groupedData.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Data'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchHealthData,
          ),
        ],
      ),
      body: Column(
        children: [
          if (isLoading)
            LinearProgressIndicator(
              backgroundColor: Colors.grey[300],
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.teal),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              statusMessage,
              style: TextStyle(
                color: isLoading ? Colors.blue : Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: groupedData.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.health_and_safety,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No health data available',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Make sure health permissions are granted\nand health data is available on your device',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: sortedDates.length,
                    itemBuilder: (context, index) {
                      final date = sortedDates[index];
                      final dayData = groupedData[date]!;
                      return _buildDayCard(date, dayData);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
