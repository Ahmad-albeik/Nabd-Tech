import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/exercise_videos.dart';
import '../utils_nutrition_calculator.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.hideBottomNav = false});

  final bool hideBottomNav;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int selectedTab = 0;

  late Future<Map<String, dynamic>?> activityFuture;
  ExerciseVideo? dailyVideo;

  @override
  void initState() {
    super.initState();
    loadVideo();
    loadData();
  }

  void loadData() {
    activityFuture = fetchActivity();
  }

  Future<void> loadVideo() async {
    final videos = await loadExerciseVideos();
    if (!mounted) return;

    setState(() {
      dailyVideo = pickDailyVideo(videos);
    });
  }

  Future<Map<String, dynamic>?> fetchActivity() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (selectedTab == 0) {
      return await Supabase.instance.client
          .from('daily_activity')
          .select()
          .eq('user_id', user.id)
          .order('activity_date', ascending: false)
          .limit(1)
          .maybeSingle();
    }

    String startDate;

    if (selectedTab == 1) {
      final weekStart = today.subtract(Duration(days: today.weekday - 1));
      startDate = weekStart.toIso8601String().split('T').first;
    } else {
      final monthStart = DateTime(today.year, today.month, 1);
      startDate = monthStart.toIso8601String().split('T').first;
    }

    final endDate = today.toIso8601String().split('T').first;

    final rows = await Supabase.instance.client
        .from('daily_activity')
        .select()
        .eq('user_id', user.id)
        .gte('activity_date', startDate)
        .lte('activity_date', endDate)
        .order('activity_date', ascending: false);

    final list = List<Map<String, dynamic>>.from(rows);

    if (list.isEmpty) return null;

    final latest = list.first;

    int calories = 0;
    int carbs = 0;
    int protein = 0;
    int fat = 0;

    for (final row in list) {
      calories += ((row['calories'] ?? 0) as num).toInt();
      carbs += ((row['carbs'] ?? 0) as num).toInt();
      protein += ((row['protein'] ?? 0) as num).toInt();
      fat += ((row['fat'] ?? 0) as num).toInt();
    }

    final days = list.length;

    return {
      ...latest,
      'calories': calories,
      'carbs': carbs,
      'protein': protein,
      'fat': fat,
      'calories_goal': ((latest['calories_goal'] ?? 0) as num).toInt() * days,
      'carbs_goal': ((latest['carbs_goal'] ?? 0) as num).toInt() * days,
      'protein_goal': ((latest['protein_goal'] ?? 0) as num).toInt() * days,
      'fat_goal': ((latest['fat_goal'] ?? 0) as num).toInt() * days,
    };
  }

  Future<void> refreshData() async {
    setState(() {
      loadData();
    });
    await activityFuture;
  }

  Future<void> openVideo(ExerciseVideo video) async {
    try {
      final url = video.url.trim();

      if (url.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video URL is empty')),
        );
        return;
      }

      final uri = Uri.parse(url);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open workout video')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error opening video: $e')),
      );
    }
  }

  String formatDate(String? rawDate) {
    if (rawDate == null || rawDate.isEmpty) return 'No date';

    try {
      final date = DateTime.parse(rawDate);

      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];

      return '${months[date.month - 1]} ${date.day}';
    } catch (_) {
      return rawDate;
    }
  }

  String normalizeGoal(String goal) {
    final value = goal.toLowerCase();

    if (value.contains('lose')) return 'lose_weight';
    if (value.contains('gain')) return 'gain_weight';
    if (value.contains('maintain')) return 'maintain_weight';

    return 'maintain_weight';
  }

  int calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;

    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }

    return age;
  }

  NutritionPlan? getNutritionPlan() {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata ?? {};

    final gender = (metadata['gender'] ?? '').toString();
    final birthDateText = metadata['birth_date']?.toString();

    if (gender.isEmpty || birthDateText == null) {
      return null;
    }

    try {
      final birthDate = DateTime.parse(birthDateText);
      final age = calculateAge(birthDate);

      final height = (metadata['height_cm'] as num?)?.toDouble() ?? 170;
      final weight = (metadata['weight_kg'] as num?)?.toDouble() ?? 70;
      final exercises =
          (metadata['exercise_per_day'] as num?)?.toInt() ?? 0;
      final sleep = (metadata['sleep_hours'] as num?)?.toDouble() ?? 8;
      final goal = normalizeGoal(
        (metadata['goal'] ?? 'maintain_weight').toString(),
      );

      if (age <= 0 || age >= 120) return null;

      return NutritionCalculator.calculate(
        gender: gender,
        age: age,
        heightCm: height,
        weightKg: weight,
        exercisesPerDay: exercises,
        goal: goal,
        sleepHours: sleep,
      );
    } catch (_) {
      return null;
    }
  }

  String getActivityTitle(Map<String, dynamic>? activity) {
    if (selectedTab == 0) {
      return formatDate(
        activity?['activity_date']?.toString() ??
            DateTime.now().toIso8601String(),
      );
    }

    if (selectedTab == 1) return 'This Week';

    return 'This Month';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor =
    isDark ? const Color(0xFF15121C) : const Color(0xFFF6F1FF);
    final cardColor = isDark ? const Color(0xFF24202E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.white70 : Colors.grey;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refreshData,
          child: FutureBuilder<Map<String, dynamic>?>(
            future: activityFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading activity data',
                    style: TextStyle(color: textColor),
                  ),
                );
              }

              final activity = snapshot.data;
              final plan = getNutritionPlan();

              final calories =
              ((activity?['calories'] ?? 0) as num).toInt();
              final caloriesGoal =
              ((activity?['calories_goal'] ??
                  plan?.targetCalories ??
                  1800)
              as num)
                  .toInt();

              final carbs = ((activity?['carbs'] ?? 0) as num).toInt();
              final carbsGoal =
              ((activity?['carbs_goal'] ?? plan?.carbsGrams ?? 60)
              as num)
                  .toInt();

              final protein =
              ((activity?['protein'] ?? 0) as num).toInt();
              final proteinGoal =
              ((activity?['protein_goal'] ?? plan?.proteinGrams ?? 60)
              as num)
                  .toInt();

              final fat = ((activity?['fat'] ?? 0) as num).toInt();
              final fatGoal =
              ((activity?['fat_goal'] ?? plan?.fatGrams ?? 60) as num)
                  .toInt();

              final streak =
              ((activity?['streak_days'] ?? 1) as num).toInt();

              final progress = caloriesGoal <= 0
                  ? 0.0
                  : (calories / caloriesGoal).clamp(0.0, 1.0);

              return SingleChildScrollView(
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
                    Center(
                      child: Text(
                        'Activity',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    buildTabs(textColor, isDark),

                    const SizedBox(height: 22),

                    buildMainActivityCard(
                      title: getActivityTitle(activity),
                      streak: streak,
                      calories: calories,
                      caloriesGoal: caloriesGoal,
                      progress: progress,
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        buildMacroCard(
                          'Carb',
                          carbs,
                          carbsGoal,
                          cardColor,
                          textColor,
                          subTextColor,
                        ),
                        const SizedBox(width: 10),
                        buildMacroCard(
                          'Protein',
                          protein,
                          proteinGoal,
                          cardColor,
                          textColor,
                          subTextColor,
                        ),
                        const SizedBox(width: 10),
                        buildMacroCard(
                          'Fat',
                          fat,
                          fatGoal,
                          cardColor,
                          textColor,
                          subTextColor,
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    if (plan != null)
                      buildPlanCard(
                        plan: plan,
                        cardColor: cardColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                      ),

                    const SizedBox(height: 26),

                    Text(
                      'Today\'s Workout',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),

                    const SizedBox(height: 12),

                    if (dailyVideo != null)
                      buildVideoCard(
                        video: dailyVideo!,
                        cardColor: cardColor,
                        textColor: textColor,
                        subTextColor: subTextColor,
                        isDark: isDark,
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget buildTabs(Color textColor, bool isDark) {
    return Row(
      children: [
        buildTab('Daily', 0, textColor, isDark),
        const SizedBox(width: 10),
        buildTab('Weekly', 1, textColor, isDark),
        const SizedBox(width: 10),
        buildTab('Monthly', 2, textColor, isDark),
      ],
    );
  }

  Widget buildTab(String title, int index, Color textColor, bool isDark) {
    final selected = selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedTab = index;
            loadData();
          });
        },
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF5E35B1)
                : isDark
                ? const Color(0xFF24202E)
                : Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected ? Colors.white : textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildMainActivityCard({
    required String title,
    required int streak,
    required int calories,
    required int caloriesGoal,
    required double progress,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF5E35B1),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                  ),
                ),
              ),
              Text(
                '$streak Day Streak',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          SizedBox(
            height: 150,
            width: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 150,
                  width: 150,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$calories',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'of $caloriesGoal kcal',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMacroCard(
      String title,
      int value,
      int goal,
      Color cardColor,
      Color textColor,
      Color subTextColor,
      ) {
    return Expanded(
      child: Container(
        height: 90,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$value / ${goal}g',
              style: TextStyle(
                color: subTextColor,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildPlanCard({
    required NutritionPlan plan,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Calculated plan',
            style: TextStyle(
              color: textColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              buildInfoBox('BMR', '${plan.bmr} kcal', textColor, subTextColor),
              const SizedBox(width: 10),
              buildInfoBox('TDEE', '${plan.tdee} kcal', textColor, subTextColor),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              buildInfoBox(
                'Water',
                '${plan.waterLiters.toStringAsFixed(1)} L',
                textColor,
                subTextColor,
              ),
              const SizedBox(width: 10),
              buildInfoBox(
                'Sleep score',
                '${plan.sleepScore}%',
                textColor,
                subTextColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildInfoBox(
      String title,
      String value,
      Color textColor,
      Color subTextColor,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF6A35C0).withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: subTextColor)),
            const SizedBox(height: 5),
            Text(
              value,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildVideoCard({
    required ExerciseVideo video,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: () => openVideo(video),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(18)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      video.thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: isDark
                            ? const Color(0xFF24202E)
                            : const Color(0xFFEDE7F6),
                        child: const Icon(
                          Icons.play_circle_outline,
                          size: 60,
                          color: Color(0xFF5E35B1),
                        ),
                      ),
                    ),
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill,
                        size: 62,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${video.durationMinutes} min',
                    style: TextStyle(color: subTextColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}