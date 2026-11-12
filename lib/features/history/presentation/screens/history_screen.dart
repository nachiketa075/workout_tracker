import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/screen_top_header.dart';

/// Foundation screen for Workout History view in the clean light design system.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenTopHeader(
                eyebrow: 'HISTORY',
                title: 'History',
              ),
              SizedBox(height: AppTokens.spaceXl),
              EmptyStateView(
                icon: Icons.calendar_month_rounded,
                title: 'No workouts yet',
                message: 'No completed workouts recorded yet.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
