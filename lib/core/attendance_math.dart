/// Pure attendance percentage and skip/attend guidance math.
class AttendanceSummary {
  const AttendanceSummary({
    required this.attended,
    required this.total,
    required this.percentage,
    required this.canSkip,
    required this.needToAttend,
  });

  final int attended;
  final int total;
  final double percentage;
  final int canSkip;
  final int needToAttend;
}

double calculatePercentage(int attended, int total) {
  if (total <= 0) return 0.0;
  return (attended / total) * 100.0;
}

/// Number of consecutive future classes that can be skipped while staying
/// at or above [targetPercent]. Returns 0 if already below target.
int canSkipClasses(int attended, int total, double targetPercent) {
  if (total <= 0 || targetPercent <= 0) return 0;
  final target = targetPercent / 100.0;
  if (attended / total < target) return 0;
  // attended / (total + k) >= target  =>  k <= attended / target - total
  final maxTotal = (attended / target).floor();
  final skip = maxTotal - total;
  return skip > 0 ? skip : 0;
}

/// Number of consecutive future classes that must be attended to reach
/// [targetPercent]. Returns 0 if already at or above target.
int classesNeededToReachTarget(
  int attended,
  int total,
  double targetPercent,
) {
  if (targetPercent <= 0) return 0;
  final target = targetPercent / 100.0;
  if (total > 0 && (attended / total) >= target) return 0;
  if (total == 0) return 1;
  if (target >= 1.0) {
    return attended == total ? 0 : 999;
  }
  // (attended + k) / (total + k) >= target
  // k * (1 - target) >= target * total - attended
  final numerator = (target * total) - attended;
  if (numerator <= 0) return 0;
  return (numerator / (1.0 - target)).ceil();
}

AttendanceSummary summarizeAttendance({
  required int attended,
  required int total,
  required double targetPercent,
}) {
  return AttendanceSummary(
    attended: attended,
    total: total,
    percentage: calculatePercentage(attended, total),
    canSkip: canSkipClasses(attended, total, targetPercent),
    needToAttend: classesNeededToReachTarget(attended, total, targetPercent),
  );
}
