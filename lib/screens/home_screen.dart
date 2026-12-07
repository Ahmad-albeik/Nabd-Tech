import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'notifications_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.hideBottomNav = false});

  final bool hideBottomNav;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<HealthData> _healthFuture;

  @override
  void initState() {
    super.initState();
    _healthFuture = fetchLatestHealthData();
  }

  Future<HealthData> fetchLatestHealthData() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return HealthData.empty();
    }

    final response = await Supabase.instance.client
        .from('health_metrics')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (response == null) {
      return HealthData.empty();
    }

    return HealthData.fromMap(response);
  }

  Future<void> refreshData() async {
    setState(() {
      _healthFuture = fetchLatestHealthData();
    });
    await _healthFuture;
  }

  String getGreeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  String getUserName() {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata;
    final fullName = metadata?['full_name'];

    if (fullName is String && fullName.trim().isNotEmpty) {
      return fullName.trim().split(' ').first;
    }

    final email = user?.email;
    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'User';
  }

  String? getAvatarUrl() {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata;
    final avatarUrl = metadata?['avatar_url'];

    if (avatarUrl is String && avatarUrl.trim().isNotEmpty) {
      return avatarUrl.trim().replaceFirst(
        '.storage.supabase.co',
        '.supabase.co/storage',
      );
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor =
    isDark ? const Color(0xFF15121C) : const Color(0xFFF6F1FF);

    final cardColor =
    isDark ? const Color(0xFF24202E) : Colors.white;

    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.white70 : Colors.grey;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: FutureBuilder<HealthData>(
          future: _healthFuture,
          builder: (context, snapshot) {
            final data = snapshot.data ?? HealthData.empty();

            return RefreshIndicator(
              onRefresh: refreshData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  widget.hideBottomNav ? 120 : 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildHeader(textColor, subTextColor, isDark),
                    const SizedBox(height: 22),

                    buildOverviewCard(data),
                    const SizedBox(height: 24),

                    Text(
                      'Vitals',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: buildSmallCard(
                            icon: Icons.favorite,
                            title: 'Blood pressure',
                            value:
                            '${data.bloodPressureSys}/${data.bloodPressureDia}',
                            unit: 'mmHg',
                            color: Colors.red,
                            cardColor: cardColor,
                            textColor: textColor,
                            subTextColor: subTextColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: buildSmallCard(
                            icon: Icons.bloodtype,
                            title: 'Blood sugar',
                            value: '${data.bloodSugar}',
                            unit: 'mg/dl',
                            color: Colors.redAccent,
                            cardColor: cardColor,
                            textColor: textColor,
                            subTextColor: subTextColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: buildSmallCard(
                            icon: Icons.thermostat,
                            title: 'Temperature',
                            value: data.temperature.toStringAsFixed(1),
                            unit: '°C',
                            color: Colors.orange,
                            cardColor: cardColor,
                            textColor: textColor,
                            subTextColor: subTextColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: buildSmallCard(
                            icon: Icons.local_fire_department,
                            title: 'Calories',
                            value: '${data.calories}',
                            unit: 'kcal',
                            color: Colors.deepOrange,
                            cardColor: cardColor,
                            textColor: textColor,
                            subTextColor: subTextColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Wellness',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 12),

                    buildProgressCard(
                      icon: Icons.water_drop,
                      title: 'Hydration',
                      value: '${data.hydration.toStringAsFixed(1)} L',
                      progress: (data.hydration / 3).clamp(0.0, 1.0),
                      color: Colors.blue,
                      cardColor: cardColor,
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),

                    const SizedBox(height: 12),

                    buildProgressCard(
                      icon: Icons.bedtime,
                      title: 'Sleep',
                      value: '${data.sleepHours} hours',
                      progress: (data.sleepHours / 9).clamp(0.0, 1.0),
                      color: Colors.deepPurple,
                      cardColor: cardColor,
                      textColor: textColor,
                      subTextColor: subTextColor,
                    ),

                    if (snapshot.connectionState ==
                        ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.only(top: 30),
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      ),

                    if (snapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.only(top: 20),
                        child: Text(
                          'Could not load health data. Pull to refresh.',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget buildHeader(
      Color textColor,
      Color subTextColor,
      bool isDark,
      ) {
    final avatarUrl = getAvatarUrl();

    return Row(
      children: [
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfileScreen(),
              ),
            );
          },
          child: CircleAvatar(
            radius: 25,
            backgroundColor: Colors.white,
            backgroundImage:
            avatarUrl != null ? NetworkImage(avatarUrl) : null,
            child: avatarUrl == null
                ? const Icon(
              Icons.person,
              color: Colors.grey,
            )
                : null,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${getGreeting()},',
                style: TextStyle(
                  color: subTextColor,
                  fontSize: 14,
                ),
              ),
              Text(
                getUserName(),
                style: TextStyle(
                  color: textColor,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        IconButton(
          icon: Icon(
            Icons.notifications_none,
            color: textColor,
            size: 30,
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationsScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget buildOverviewCard(HealthData data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF5E35B1),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily overview',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              buildOverviewItem(
                Icons.local_fire_department,
                '${data.calories}',
                'kcal',
              ),
              buildOverviewItem(
                Icons.water_drop,
                data.hydration.toStringAsFixed(1),
                'L',
              ),
              buildOverviewItem(
                Icons.bedtime,
                '${data.sleepHours}',
                'hr',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildOverviewItem(
      IconData icon,
      String value,
      String unit,
      ) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 28,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            unit,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSmallCard({
    required IconData icon,
    required String title,
    required String value,
    required String unit,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: color,
            size: 30,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              color: subTextColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            unit,
            style: TextStyle(
              color: subTextColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProgressCard({
    required IconData icon,
    required String title,
    required String value,
    required double progress,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: color,
            size: 32,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor:
                  subTextColor.withOpacity(0.2),
                  valueColor:
                  AlwaysStoppedAnimation<Color>(color),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class HealthData {
  final int bloodPressureSys;
  final int bloodPressureDia;
  final int bloodSugar;
  final double temperature;
  final int calories;
  final double hydration;
  final int sleepHours;

  HealthData({
    required this.bloodPressureSys,
    required this.bloodPressureDia,
    required this.bloodSugar,
    required this.temperature,
    required this.calories,
    required this.hydration,
    required this.sleepHours,
  });

  factory HealthData.empty() {
    return HealthData(
      bloodPressureSys: 120,
      bloodPressureDia: 80,
      bloodSugar: 95,
      temperature: 36.7,
      calories: 320,
      hydration: 2.5,
      sleepHours: 8,
    );
  }

  factory HealthData.fromMap(Map<String, dynamic> map) {
    int readInt(dynamic value, int fallback) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return fallback;
    }

    double readDouble(dynamic value, double fallback) {
      if (value is double) return value;
      if (value is num) return value.toDouble();
      return fallback;
    }

    return HealthData(
      bloodPressureSys:
      readInt(map['blood_pressure_sys'], 120),
      bloodPressureDia:
      readInt(map['blood_pressure_dia'], 80),
      bloodSugar: readInt(map['blood_sugar'], 95),
      temperature:
      readDouble(map['temperature'], 36.7),
      calories: readInt(map['calories'], 320),
      hydration: readDouble(map['hydration'], 2.5),
      sleepHours: readInt(map['sleep_hours'], 8),
    );
  }
}