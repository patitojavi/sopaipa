import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/daily_log_provider.dart';
import 'providers/meal_plan_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/progress_provider.dart';
import 'screens/home_shell_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme/sopaipa_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SopaipaApp());
}

class SopaipaApp extends StatelessWidget {
  const SopaipaApp({
    super.key,
    this.profileProvider,
    this.dailyLogProvider,
    this.progressProvider,
    this.mealPlanProvider,
  });

  final ProfileProvider? profileProvider;
  final DailyLogProvider? dailyLogProvider;
  final ProgressProvider? progressProvider;
  final MealPlanProvider? mealPlanProvider;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'Sopaipillapp',
      debugShowCheckedModeBanner: false,
      theme: SopaipaTheme.buildDarkTheme(),
      darkTheme: SopaipaTheme.buildDarkTheme(),
      themeMode: ThemeMode.dark,
      home: const _RootRouter(),
    );

    return MultiProvider(
      providers: [
        if (profileProvider != null)
          ChangeNotifierProvider<ProfileProvider>.value(
            value: profileProvider!,
          )
        else
          ChangeNotifierProvider<ProfileProvider>(
            create: (_) => ProfileProvider()..loadProfile(),
          ),
        if (dailyLogProvider != null)
          ChangeNotifierProvider<DailyLogProvider>.value(
            value: dailyLogProvider!,
          )
        else
          ChangeNotifierProvider<DailyLogProvider>(
            create: (_) => DailyLogProvider(),
          ),
        if (progressProvider != null)
          ChangeNotifierProvider<ProgressProvider>.value(
            value: progressProvider!,
          )
        else
          ChangeNotifierProvider<ProgressProvider>(
            create: (_) => ProgressProvider(),
          ),
        if (mealPlanProvider != null)
          ChangeNotifierProvider<MealPlanProvider>.value(
            value: mealPlanProvider!,
          )
        else
          ChangeNotifierProvider<MealPlanProvider>(
            create: (_) => MealPlanProvider(),
          ),
      ],
      child: app,
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (!provider.hasProfile) {
      return const OnboardingScreen();
    }

    return const HomeShellScreen();
  }
}
