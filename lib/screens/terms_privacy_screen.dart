import 'package:material_ui/material_ui.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Terms & Privacy Policy')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'PresentMe Terms of Service & Privacy Policy',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            '1. Purpose & Portal Independence\n'
            'PresentMe is a personal attendance evidence tracker. It does NOT '
            'access, scrape, log into, or modify any university portal.\n\n'
            '2. Data We Collect\n'
            'When you create an account, we store your email, optional name & '
            'university, campus/exclusion zones, subjects, timetable, and '
            'tamper-evident attendance proofs (timestamp, GPS accuracy, '
            'distance from zone centre, and SHA-256 proof code).\n\n'
            '3. AI Timetable Extraction\n'
            'When you upload a timetable screenshot, the image is sent over '
            'HTTPS to our secure server proxy to extract class slots and is '
            'not shared publicly.\n\n'
            '4. Model Training Consent\n'
            'If you opt in to ML training consent during sign up, anonymized '
            'attendance patterns (hashed user ID, day/time, campus duration, '
            'portal mismatch flags) may be used to train attendance-prediction '
            'and anti-spoofing models.\n\n'
            '5. Security & Your Rights\n'
            'All data is protected in transit by TLS and at rest by Row-Level '
            'Security (only your authenticated account can access your rows). '
            'You can export or permanently delete your account and all data '
            'at any time from Setup → Account & Delete All Data.',
          ),
        ],
      ),
    );
  }
}
