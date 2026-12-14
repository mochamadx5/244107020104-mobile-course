// ignore_for_file: deprecated_member_use
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prefs.dart';

final prefsRepositoryProvider = Provider((ref) => PrefsRepository());

final darkModeProvider = AsyncNotifierProvider<DarkModeNotifier, bool>(
  DarkModeNotifier.new,
);

class DarkModeNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(prefsRepositoryProvider).getDarkMode();

  Future<void> toggle() async {
    final next = !(state.value ?? false);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(prefsRepositoryProvider).setDarkMode(next);
      return next;
    });
  }
}

final lastOpenedProvider = FutureProvider<String?>((ref) {
  return ref.watch(prefsRepositoryProvider).getLastOpened();
});

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  Future<void> _sendBetaFeedbackEvent(BuildContext context) async {
    if (Firebase.apps.isNotEmpty) {
      await FirebaseAnalytics.instance.logEvent(
        name: 'beta_feedback_sent',
        parameters: const {
          'screen_name': 'settings',
          'release_channel': 'internal_beta',
        },
      );
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Event beta_feedback_sent dicatat ke Analytics'),
      ),
    );
  }

  Future<void> _sendNonFatalError(BuildContext context) async {
    if (Firebase.apps.isNotEmpty) {
      await FirebaseCrashlytics.instance.recordError(
        StateError('Simulated non-fatal beta check'),
        StackTrace.current,
        reason: 'Manual non-fatal telemetry verification',
        fatal: false,
      );
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laporan error non-fatal dikirim ke Crashlytics'),
      ),
    );
  }

  void _triggerTestCrash() {
    if (Firebase.apps.isNotEmpty) {
      FirebaseCrashlytics.instance.crash();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final darkModeAsync = ref.watch(darkModeProvider);
    final lastOpenedAsync = ref.watch(lastOpenedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Tema Gelap'),
            value: darkModeAsync.value ?? false,
            onChanged: (val) {
              ref.read(darkModeProvider.notifier).toggle();
            },
          ),
          ListTile(
            title: const Text('Terakhir Dibuka'),
            subtitle: Text(lastOpenedAsync.value ?? 'Belum ada data'),
          ),
          if (kDebugMode) ...[
            const Divider(),
            const ListTile(
              title: Text(
                'Beta Monitoring & Telemetry (v1.2.0+3)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Gunakan kontrol berikut pada perangkat uji untuk memverifikasi Analytics & Crashlytics.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.analytics_outlined),
              title: const Text('Kirim Event Analytics (beta_feedback_sent)'),
              subtitle: const Text('Mencatat parameter non-sensitif tanpa PII'),
              onTap: () => _sendBetaFeedbackEvent(context),
            ),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Uji Error Non-Fatal Crashlytics'),
              subtitle: const Text(
                'Mengirim pengecualian terkendali tanpa menutup aplikasi',
              ),
              onTap: () => _sendNonFatalError(context),
            ),
            ListTile(
              leading: const Icon(Icons.warning_amber_rounded),
              title: const Text('Uji Fatal Crash (Perangkat Uji)'),
              subtitle: const Text('Memaksa crash untuk verifikasi stack trace rilis'),
              onTap: _triggerTestCrash,
            ),
          ],
        ],
      ),
    );
  }
}
