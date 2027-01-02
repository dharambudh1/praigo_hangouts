// Purpose: App entry point, lightweight startup, error boundary, keyboard dismissal, and splash gate.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers.dart';
import 'ui/home_screen.dart';
import 'ui/theme.dart';

/// Instant, non-blocking app entry point.
/// Local storage initializes asynchronously via [prefsInitProvider].
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Friendly fallback UI if an unexpected widget build error ever happens.
  ErrorWidget.builder = (details) => const Material(
    color: AppColors.canvas,
    child: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Something went wrong. Please restart the app.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSub, fontSize: 15),
        ),
      ),
    ),
  );

  runApp(const ProviderScope(child: PraigoApp()));
}

/// Root widget.
/// - Tapping non-interactive space closes the keyboard cleanly.
/// - Frames a mobile-width view on wider screens while respecting OS SafeAreas.
class PraigoApp extends StatelessWidget {
  const PraigoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PRAiGO · Campus Hangouts',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: ColoredBox(
          color: AppColors.outerBackdrop,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.canvas,
                  border: Border.symmetric(
                    vertical: BorderSide(color: AppColors.border),
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
      home: const _AppGate(),
    );
  }
}

/// Shows a lightweight splash screen while SharedPreferences loads.
/// Always opens [HomeScreen] cleanly (falls back to in-memory data on error).
class _AppGate extends ConsumerWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(appReadyProvider);
    if (!ready) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('PRAiGO', style: ionioHeading(size: 32, weight: FontWeight.w700)),
                const SizedBox(height: 14),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const HomeScreen();
  }
}
