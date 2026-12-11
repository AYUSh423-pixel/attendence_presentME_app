import 'package:material_ui/material_ui.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Legal, Terms & Privacy'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Terms of Service'),
              Tab(text: 'Privacy Policy'),
              Tab(text: 'Liability & Disclaimer'),
              Tab(text: 'AI & Data Rights'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _LegalPage(
              title: 'Terms of Service',
              updated: 'Effective Date: December 2026',
              sections: [
                _LegalSection(
                  heading: '1. Acceptance of Terms',
                  body:
                      'By creating an account, accessing the PresentMe website, '
                      'or installing the PresentMe mobile application ("Service"), '
                      'you agree to be bound by these Terms of Service and our '
                      'Privacy Policy. If you do not agree, do not use the Service.',
                ),
                _LegalSection(
                  heading: '2. Personal Evidence Tool Only',
                  body:
                      'PresentMe is an independent personal attendance log for '
                      'students. It is NOT affiliated with, endorsed by, or '
                      'connected to any university, college, or educational '
                      'portal. PresentMe never scrapes, logs into, or modifies '
                      'any university system.',
                ),
                _LegalSection(
                  heading: '3. Acceptable Use & Anti-Spoofing',
                  body:
                      'You agree to use PresentMe lawfully and honestly. You '
                      'must not use mock GPS apps, location spoofing tools, '
                      'reverse engineering, automated bots, or attempts to '
                      'bypass Row-Level Security or server rate limits. Accounts '
                      'engaging in abuse may be suspended or terminated.',
                ),
                _LegalSection(
                  heading: '4. User Responsibility',
                  body:
                      'You are solely responsible for verifying your own '
                      'official attendance on your university portal, keeping '
                      'your login credentials secure, and configuring accurate '
                      'campus zones and timetables.',
                ),
              ],
            ),
            _LegalPage(
              title: 'Privacy Policy',
              updated: 'Effective Date: December 2026',
              sections: [
                _LegalSection(
                  heading: '1. Information We Collect',
                  body:
                      '• Account Data: Email address, optional full name, and '
                      'university name.\n'
                      '• Schedule & Zone Data: Campus/exclusion zone coordinates, '
                      'radii, subjects, and timetable slots.\n'
                      '• Proof Records: Class timestamps, GPS accuracy, distance '
                      'from zone centre, mock-location flag, minutes on campus, '
                      'portal P/A status, and SHA-256 proof hashes.',
                ),
                _LegalSection(
                  heading: '2. How Data Is Stored & Secured',
                  body:
                      'Data is cached locally on your device and synced over '
                      'HTTPS/TLS to Supabase (PostgreSQL) protected by strict '
                      'Row-Level Security (RLS) so only your authenticated '
                      'account can read or write your records.',
                ),
                _LegalSection(
                  heading: '3. Third-Party Processors',
                  body:
                      '• Supabase: Authentication, database hosting, and Edge '
                      'Functions.\n'
                      '• Cloudflare Pages: Web hosting and global CDN.\n'
                      '• OpenStreetMap: Map tile rendering for zone selection.\n'
                      '• Google Gemini API (via server proxy): Processes '
                      'uploaded timetable screenshots solely to extract class '
                      'schedules.',
                ),
                _LegalSection(
                  heading: '4. No Sale of Personal Data',
                  body:
                      'PresentMe does NOT sell, rent, or trade your personal '
                      'information or raw GPS coordinates to advertisers or '
                      'data brokers.',
                ),
              ],
            ),
            _LegalPage(
              title: 'Disclaimer & Limitation of Liability',
              updated: 'Important Legal Protections',
              sections: [
                _LegalSection(
                  heading: '1. Provided "AS IS" & "AS AVAILABLE"',
                  body:
                      'PresentMe is developed and maintained by an independent '
                      'solo developer and is provided strictly on an "AS IS" '
                      'and "AS AVAILABLE" basis without warranties of any kind, '
                      'express or implied, including accuracy, reliability, '
                      'uninterrupted availability, or fitness for a particular '
                      'purpose.',
                ),
                _LegalSection(
                  heading: '2. No Academic or Legal Guarantee',
                  body:
                      'GPS drift, indoor signal loss, Android Doze/OEM battery '
                      'killers, network outages, or user misconfiguration can '
                      'prevent background detection. Your university is the '
                      'sole authority on official attendance. The developer is '
                      'NOT responsible for missed classes, detention, exam '
                      'ineligibility, grade impact, or portal disputes.',
                ),
                _LegalSection(
                  heading: '3. Limitation of Liability & Indemnification',
                  body:
                      'To the maximum extent permitted by applicable law, the '
                      'developer shall not be liable for any direct, indirect, '
                      'incidental, special, consequential, or punitive damages '
                      'arising from your use of or inability to use PresentMe. '
                      'You agree to indemnify and hold harmless the developer '
                      'from any claims arising out of your misuse of the app.',
                ),
                _LegalSection(
                  heading: '4. Severability & Changes',
                  body:
                      'If any provision of these Terms is found unenforceable, '
                      'the remaining provisions remain in full force. Terms may '
                      'be updated periodically; continued use constitutes '
                      'acceptance.',
                ),
              ],
            ),
            _LegalPage(
              title: 'AI Processing & Your Data Rights',
              updated: 'GDPR / India DPDP Compliance',
              sections: [
                _LegalSection(
                  heading: '1. Anonymized ML Training Consent',
                  body:
                      'If you opt in during sign up, anonymized attendance '
                      'features (one-way SHA-256 hashed user ID, day/time, '
                      'campus duration, GPS accuracy, portal mismatch flags) '
                      'may be used to train attendance-prediction and '
                      'anti-spoofing models. Raw emails and names are excluded '
                      'from the training view.',
                ),
                _LegalSection(
                  heading: '2. Right to Export & Delete',
                  body:
                      'You may export all your data anytime via Setup → Backup '
                      '& Restore (JSON), or permanently delete your account '
                      'and all associated cloud & local records via Setup → '
                      'Delete All Data.',
                ),
                _LegalSection(
                  heading: '3. Age Requirement',
                  body:
                      'You must be at least 16 years old (or the minimum age '
                      'of digital consent in your jurisdiction) to create an '
                      'account.',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalPage extends StatelessWidget {
  const _LegalPage({
    required this.title,
    required this.updated,
    required this.sections,
  });

  final String title;
  final String updated;
  final List<_LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(updated, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        ...sections.map(
          (s) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.heading,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(s.body, style: const TextStyle(height: 1.5)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegalSection {
  const _LegalSection({required this.heading, required this.body});

  final String heading;
  final String body;
}
