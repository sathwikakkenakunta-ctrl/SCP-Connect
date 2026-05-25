/// Centralized service for parsing student PIN format.
///
/// PIN format: `YYXXX-BC-NNN`
///   - YY   = two-digit join year (e.g. 24 → 2024)
///   - XXX  = college/sequence digits
///   - BC   = branch code
///   - NNN  = student number
class PinParserService {
  PinParserService._();

  static final RegExp _pinPattern = RegExp(
    r'^(\d{2})\d+-([A-Za-z]{2})-\d+$',
  );

  static const Map<String, String> _branchMap = {
    'CS': 'CSE',
    'CE': 'CE',
    'EE': 'EEE',
    'MN': 'MN',
    'ME': 'ME',
  };

  /// Returns `true` when [pin] matches the expected student PIN format.
  static bool isStudentPin(String? pin) {
    if (pin == null || pin.trim().isEmpty) return false;
    return _pinPattern.hasMatch(pin.trim());
  }

  /// Extracts the two-letter branch code from [pin] and maps it to the
  /// full branch name used in the `profiles` table.
  ///
  /// Returns `null` when the PIN is invalid or the branch code is unknown.
  static String? extractBranch(String? pin) {
    final code = _extractBranchCode(pin);
    if (code == null) return null;
    return _branchMap[code.toUpperCase()];
  }

  /// Extracts the full four-digit join year (e.g. `2024`) from [pin].
  ///
  /// Returns `null` when the PIN is invalid.
  static int? extractJoinYear(String? pin) {
    if (pin == null || pin.trim().isEmpty) return null;
    final match = _pinPattern.firstMatch(pin.trim());
    if (match == null) return null;
    final yy = int.tryParse(match.group(1)!);
    if (yy == null) return null;
    return 2000 + yy;
  }

  /// Calculates the current academic year from [joinYear].
  ///
  /// Formula: `currentYear - joinYear + 1`
  static int? calculateAcademicYear(int? joinYear) {
    if (joinYear == null) return null;
    final now = DateTime.now().year;
    final year = now - joinYear + 1;
    return year > 0 ? year : null;
  }

  /// Convenience method that parses [pin] and returns a record containing
  /// the resolved `branch` and `year` strings ready for the profiles table.
  ///
  /// Returns `null` when the PIN cannot be parsed.
  static ({String branch, String year})? resolve(String? pin) {
    final branch = extractBranch(pin);
    final joinYear = extractJoinYear(pin);
    final academicYear = calculateAcademicYear(joinYear);
    if (branch == null || academicYear == null) return null;
    return (branch: branch, year: academicYear.toString());
  }

  // ── private ──────────────────────────────────────────────────────────

  static String? _extractBranchCode(String? pin) {
    if (pin == null || pin.trim().isEmpty) return null;
    final match = _pinPattern.firstMatch(pin.trim());
    return match?.group(2);
  }
}
