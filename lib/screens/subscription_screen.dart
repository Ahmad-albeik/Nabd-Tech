import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, this.hideBottomNav = false});

  final bool hideBottomNav;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool isLoading = false;

  Future<void> activatePlan({
    required String planName,
    required int photoLimit,
    required int dietLimit,
  }) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Activate $planName'),
          content: Text('Do you want to pay and activate $planName plan?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Pay'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      setState(() {
        isLoading = true;
      });

      await Future.delayed(const Duration(seconds: 1));

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(
          data: {
            'subscription_plan': planName,
            'photo_limit_per_day': photoLimit,
            'diet_plan_limit_per_day': dietLimit,
            'subscription_active': true,
          },
        ),
      );

      await Supabase.instance.client.auth.refreshSession();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$planName plan activated successfully'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Subscription error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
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
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: Icon(
                      Icons.arrow_back,
                      color: textColor,
                      size: 28,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Subscription',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),

              const SizedBox(height: 8),

              Center(
                child: Text(
                  'Choose your plan',
                  style: TextStyle(
                    fontSize: 14,
                    color: subTextColor,
                  ),
                ),
              ),

              const SizedBox(height: 28),

              buildPlanCard(
                title: 'Standard',
                subtitle: 'Basic daily usage',
                features: const [
                  '3 photo capturing / day',
                  '1 diet plan / day',
                ],
                buttonText: 'Activated',
                isActivated: true,
                cardColor: cardColor,
                textColor: textColor,
                subTextColor: subTextColor,
                onTap: () {},
              ),

              buildPlanCard(
                title: 'Plus',
                subtitle: 'More daily usage',
                features: const [
                  '10 photo capturing / day',
                  '3 diet plans / day',
                ],
                buttonText: 'Choose Plus',
                cardColor: cardColor,
                textColor: textColor,
                subTextColor: subTextColor,
                onTap: () {
                  activatePlan(
                    planName: 'Plus',
                    photoLimit: 10,
                    dietLimit: 3,
                  );
                },
              ),

              buildPlanCard(
                title: 'Platinum',
                subtitle: 'Unlimited access',
                features: const [
                  'Unlimited photo capturing',
                  'Unlimited diet plans',
                ],
                buttonText: 'Choose Platinum',
                cardColor: cardColor,
                textColor: textColor,
                subTextColor: subTextColor,
                isHighlighted: true,
                onTap: () {
                  activatePlan(
                    planName: 'Platinum',
                    photoLimit: -1,
                    dietLimit: -1,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildPlanCard({
    required String title,
    required String subtitle,
    required List<String> features,
    required String buttonText,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
    required VoidCallback onTap,
    bool isHighlighted = false,
    bool isActivated = false,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isHighlighted ? const Color(0xFF5E35B1) : cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: isHighlighted ? Colors.white : textColor,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            subtitle,
            style: TextStyle(
              color: isHighlighted ? Colors.white70 : subTextColor,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 18),

          for (final feature in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: isHighlighted
                        ? Colors.white
                        : const Color(0xFF5E35B1),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      feature,
                      style: TextStyle(
                        color: isHighlighted ? Colors.white : textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: isActivated
                ? OutlinedButton(
              onPressed: null,
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: const Color(0xFF5E35B1).withOpacity(0.35),
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Activated',
                style: TextStyle(
                  color: Color(0xFF5E35B1),
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
                : ElevatedButton(
              onPressed: isLoading ? null : onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: isHighlighted
                    ? Colors.white
                    : const Color(0xFF5E35B1),
                foregroundColor: isHighlighted
                    ? const Color(0xFF5E35B1)
                    : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                isLoading ? 'Loading...' : buttonText,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}