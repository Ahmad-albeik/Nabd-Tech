import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils_diet_plan_generator.dart';

class DietPlanScreen extends StatefulWidget {
  const DietPlanScreen({super.key, this.hideBottomNav = false});

  final bool hideBottomNav;

  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  int seed = int.parse(
    DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', ''),
  );

  void refreshPlan() {
    setState(() {
      seed = DateTime.now().millisecondsSinceEpoch;
    });
  }

  DietPlan getPlan() {
    final metadata =
        Supabase.instance.client.auth.currentUser?.userMetadata ?? {};
    return DietPlanGenerator.generate(metadata, seed: seed);
  }

  String getGoalText(Map<String, dynamic> metadata) {
    final goal = metadata['goal'];

    if (goal == 'lose_weight') return 'Lose Weight';
    if (goal == 'gain_weight') return 'Gain Weight';
    if (goal == 'maintain_weight') return 'Maintain Weight';

    return 'Balanced Diet';
  }

  @override
  Widget build(BuildContext context) {
    final metadata =
        Supabase.instance.client.auth.currentUser?.userMetadata ?? {};

    final plan = getPlan();
    final bmr = metadata['recommended_bmr'] ?? 0;
    final tdee = metadata['recommended_tdee'] ?? 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
    isDark ? const Color(0xFF15121C) : const Color(0xFFF6F1FF);
    final cardColor = isDark ? const Color(0xFF24202E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black;
    final subTextColor = isDark ? Colors.white70 : Colors.grey;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            widget.hideBottomNav ? 120 : 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Diet Plan',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              Text(
                'Personalised for your goal',
                style: TextStyle(
                  fontSize: 14,
                  color: subTextColor,
                ),
              ),

              const SizedBox(height: 20),

              buildCaloriesCard(
                goal: getGoalText(metadata),
                calories: plan.dailyCalories,
                bmr: bmr,
                tdee: tdee,
              ),
              const SizedBox(height: 24),
              Text(
                'Today\'s Nutrition Targets',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 14),

              buildMacroCard(plan),


              const SizedBox(height: 24),

              Text(
                'Today\'s Meal Plan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 12),

              for (final meal in plan.meals)
                buildMealCard(
                  meal: meal,
                  cardColor: cardColor,
                  textColor: textColor,
                  subTextColor: subTextColor,
                ),

              const SizedBox(height: 12),

              Text(
                'Your Tip',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),

              const SizedBox(height: 12),

              buildTipCard(
                title: plan.tipTitle,
                body: plan.tipBody,
                cardColor: cardColor,
                textColor: textColor,
                subTextColor: subTextColor,
              ),

              const SizedBox(height: 22),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: refreshPlan,
                  icon: const Icon(Icons.shuffle),
                  label: const Text(
                    'Refresh My Plan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF6A35C0),
                    side: const BorderSide(
                      color: Color(0xFF6A35C0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildCaloriesCard({
    required String goal,
    required int calories,
    required dynamic bmr,
    required dynamic tdee,
  }) {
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
          Text(
            goal,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$calories',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8, left: 6),
                child: Text(
                  'kcal / day',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              buildMiniInfo('BMR', '$bmr kcal'),
              const SizedBox(width: 10),
              buildMiniInfo('TDEE', '$tdee kcal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildMiniInfo(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white60)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMacroCard(DietPlan plan) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF5E35B1),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          buildMacroItem('Protein', '${plan.dailyProteinG}g'),
          buildMacroItem('Carbs', '${plan.dailyCarbsG}g'),
          buildMacroItem('Fat', '${plan.dailyFatG}g'),
          buildMacroItem('Water', '${plan.waterLiters.toStringAsFixed(1)}L'),
        ],
      ),
    );
  }

  Widget buildMacroItem(String title, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMealCard({
    required PlannedMeal meal,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                meal.emoji,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  meal.label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              Text(
                '~${meal.totalCalories} kcal',
                style: const TextStyle(
                  color: Color(0xFF6A35C0),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          for (final food in meal.items)
            buildFoodRow(
              food: food,
              textColor: textColor,
              subTextColor: subTextColor,
            ),
        ],
      ),
    );
  }

  Widget buildFoodRow({
    required FoodItem food,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            food.emoji,
            style: const TextStyle(fontSize: 21),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${food.proteinG}g P  •  ${food.carbsG}g C  •  ${food.fatG}g F',
                  style: TextStyle(
                    color: subTextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Text(
            '${food.calories} kcal',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTipCard({
    required String title,
    required String body,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb,
            color: Color(0xFF6A35C0),
            size: 30,
          ),
          const SizedBox(width: 12),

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
                const SizedBox(height: 6),
                Text(
                  body,
                  style: TextStyle(
                    color: subTextColor,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}