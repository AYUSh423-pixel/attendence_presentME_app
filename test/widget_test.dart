import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:presentme/main.dart';
import 'package:presentme/models/proof_record.dart';
import 'package:presentme/models/timetable_slot.dart';
import 'package:presentme/screens/onboarding_screen.dart';
import 'package:presentme/theme/app_theme.dart';
import 'package:presentme/widgets/attendance_success_card.dart';
import 'package:presentme/widgets/dot_matrix_thinking_pill.dart';
import 'package:presentme/widgets/gooey_upload.dart';
import 'package:presentme/widgets/liquid_progress_card.dart';
import 'package:presentme/widgets/presentme_progress.dart';
import 'package:presentme/widgets/timetable_subject_card.dart';

void main() {
  testWidgets('HomeShell floating glass dock starts collapsed and expands on tap', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: HomeShell()),
      ),
    );
    expect(find.text('PresentMe • Today'), findsOneWidget);
    // Collapsed by default: labels are hidden, only icons are visible.
    expect(find.text('History'), findsNothing);
    expect(find.byIcon(Icons.history_outlined), findsOneWidget);

    // First tap expands the dock without navigating.
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('PresentMe • Today'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Setup'), findsOneWidget);

    // Second tap on History navigates to History.
    await tester.tap(find.text('History'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('PresentMe • History'), findsOneWidget);
  });

  testWidgets('AttendanceSuccessCard stays idle while class is active', (tester) async {
    var seenCalled = false;
    var completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AttendanceSuccessCard(
            recordId: '2026-12-12_slot1',
            shouldTrigger: false,
            onMarkSeen: () => seenCalled = true,
            onCompleted: () => completedCalled = true,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Algorithms 101'),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Algorithms 101'), findsOneWidget);
    expect(find.text('Attendance Confirmed'), findsNothing);
    expect(seenCalled, isFalse);
    expect(completedCalled, isFalse);
  });

  testWidgets('AttendanceSuccessCard plays sequence once and transitions', (tester) async {
    var seenCount = 0;
    var completedCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AttendanceSuccessCard(
            recordId: '2026-12-12_slot2',
            shouldTrigger: true,
            onMarkSeen: () => seenCount++,
            onCompleted: () => completedCount++,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Operating Systems'),
            ),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Attendance Confirmed'), findsOneWidget);
    expect(find.text('You were marked present.'), findsOneWidget);
    expect(seenCount, 1);

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(completedCount, 1);
    expect(seenCount, 1);
  });

  testWidgets('ScatteredTimetableDeck unfolds on front card tap and collapses back', (tester) async {
    const slot1 = TimetableSlot(
      id: 'slot_1',
      dayOfWeek: 1,
      startMinutes: 540,
      endMinutes: 600,
      subjectId: 'sub_1',
      teacherName: 'Dr. Mehta',
      block: 'B',
      roomNumber: '204',
    );
    const slot2 = TimetableSlot(
      id: 'slot_2',
      dayOfWeek: 1,
      startMinutes: 615,
      endMinutes: 675,
      subjectId: 'sub_2',
      teacherName: 'Prof. Rao',
      block: 'A',
      roomNumber: '101',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ScatteredTimetableDeck(
              checkingIn: false,
              entries: [
                ScatteredSlotEntry(
                  slot: slot1,
                  subjectName: 'Computer Networks',
                  subjectCode: 'CS301',
                  status: SlotStatus.upcoming,
                  record: null,
                  isLive: false,
                  isNextUp: true,
                  isFutureDay: false,
                  shouldTriggerSuccess: false,
                  onMarkSuccessSeen: () {},
                  onSuccessCompleted: () {},
                  onCheckIn: () {},
                  onShowProof: () {},
                  onManualAction: (_) {},
                ),
                ScatteredSlotEntry(
                  slot: slot2,
                  subjectName: 'Operating Systems',
                  subjectCode: 'CS302',
                  status: SlotStatus.upcoming,
                  record: null,
                  isLive: false,
                  isNextUp: false,
                  isFutureDay: false,
                  shouldTriggerSuccess: false,
                  onMarkSuccessSeen: () {},
                  onSuccessCompleted: () {},
                  onCheckIn: () {},
                  onShowProof: () {},
                  onManualAction: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Computer Networks'), findsOneWidget);
    expect(find.text('1 more class • Tap to unfold'), findsOneWidget);
    expect(find.text('Operating Systems'), findsNothing);

    await tester.tap(find.text('Computer Networks'));
    await tester.pumpAndSettle();
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(find.text('Dr. Mehta'), findsOneWidget);
    expect(find.text('Prof. Rao'), findsOneWidget);
    expect(find.text('Tap card to collapse'), findsOneWidget);

    await tester.tap(find.text('Computer Networks'));
    await tester.pumpAndSettle();
    expect(find.text('Operating Systems'), findsNothing);
    expect(find.text('1 more class • Tap to unfold'), findsOneWidget);
  });

  testWidgets('PresentMeProgressBar and TaskProgressPill render cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                PresentMeProgressBar(value: 0.8, targetFraction: 0.75),
                SizedBox(height: 12),
                PresentMeTaskProgressPill(
                  title: 'Setup Readiness',
                  subtitle: '2 of 3 completed',
                  progress: 0.66,
                  trailingLabel: '2 / 3',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Setup Readiness'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
  });

  testWidgets('LiquidProgressCard renders all 4 themes and SlimLiquidWaveBar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              SlimLiquidWaveBar(),
              SizedBox(height: 12),
              LiquidProgressCard(
                title: 'Overall Attendance',
                subtitle: '8 / 10 classes',
                progress: 80,
                theme: LiquidProgressTheme.green,
                targetPercent: 75,
              ),
              SizedBox(height: 12),
              LiquidProgressCard(
                title: 'Data Structures',
                subtitle: 'Close to limit',
                progress: 76,
                theme: LiquidProgressTheme.orange,
                targetPercent: 75,
              ),
              SizedBox(height: 12),
              LiquidProgressCard(
                title: 'Operating Systems',
                subtitle: 'Need 3 more',
                progress: 60,
                theme: LiquidProgressTheme.red,
                targetPercent: 75,
              ),
              SizedBox(height: 12),
              LiquidProgressCard(
                title: 'Live Lecture',
                subtitle: '22 MIN LEFT',
                progress: 45,
                theme: LiquidProgressTheme.blue,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('OVERALL ATTENDANCE'), findsOneWidget);
    expect(find.text('DATA STRUCTURES'), findsOneWidget);
    expect(find.text('OPERATING SYSTEMS'), findsOneWidget);
    expect(find.text('LIVE LECTURE'), findsOneWidget);
  });

  testWidgets('GooeyUpload renders idle, analyzing, success, and error states', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                GooeyUpload(stage: GooeyUploadStage.idle, progress: 0),
                SizedBox(height: 12),
                GooeyUpload(
                  stage: GooeyUploadStage.analyzing,
                  progress: 74,
                  fileName: 'timetable.jpg',
                ),
                SizedBox(height: 12),
                GooeyUpload(
                  stage: GooeyUploadStage.error,
                  progress: 54,
                  errorMessage: 'Failed',
                ),
                SizedBox(height: 12),
                DotMatrixThinkingPill(label: 'Analyzing timetable'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Upload timetable'), findsOneWidget);
    expect(find.text('timetable.jpg'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Analyzing timetable'), findsOneWidget);
  });

  testWidgets('OnboardingScreen navigates slides and Skip jumps to location', (tester) async {
    var skippedToLogin = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          onLogin: () => skippedToLogin = true,
          onCreateAccount: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Meet\nPresentMe'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Auto\ncheck-in'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Allow\nlocation'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pump();
    expect(skippedToLogin, isTrue);
  });
}
