/// Unified daily game calendar supporting exact day, week, month, quarter,
/// and year boundaries plus regional box-office & streaming holiday windows.
///
/// Day 1 is January 1 of [startYear]. Every multi-day fast-forward iterates
/// [GameCalendar.advanceOneDay] so single-day and multi-week runs are identical.
library;

class GameDate {
  const GameDate({
    required this.dayIndex,
    required this.year,
    required this.month,
    required this.dayOfMonth,
    required this.dayOfYear,
    required this.dayOfWeek,
    required this.weekIndex,
    required this.weekOfYear,
    required this.quarter,
  });

  /// 1-based total simulation day.
  final int dayIndex;
  final int year;

  /// 1..12
  final int month;

  /// 1..31
  final int dayOfMonth;

  /// 1..366
  final int dayOfYear;

  /// 1 = Mon .. 7 = Sun (matches theatrical Friday/Saturday/Sunday tracking).
  final int dayOfWeek;

  /// 1-based continuous week index.
  final int weekIndex;

  /// 1..53
  final int weekOfYear;

  /// 1..4
  final int quarter;

  bool get isFriday => dayOfWeek == 5;
  bool get isWeekend => dayOfWeek >= 5; // Fri, Sat, Sun box-office weekend
  bool get isEndOfWeek => dayOfWeek == 7; // Sunday close
  bool get isEndOfMonth => dayOfMonth == GameCalendar.daysInMonth(year, month);
  int get daysRemainingInMonth => GameCalendar.daysInMonth(year, month) - dayOfMonth;
  bool get isEndOfQuarter => isEndOfMonth && (month % 3 == 0);
  bool get isEndOfYear => month == 12 && dayOfMonth == 31;
  bool get isNewYear => month == 1 && dayOfMonth == 1;

  String get monthName => GameCalendar.monthNames[month - 1];
  String get weekdayName => GameCalendar.weekdayNames[dayOfWeek - 1];

  String get shortLabel => '$monthName $dayOfMonth, $year';
  String get compactLabel => '$monthName $dayOfMonth · Y$year';
  String get isoLabel =>
      '$year-${month.toString().padLeft(2, '0')}-${dayOfMonth.toString().padLeft(2, '0')}';

  /// Theatrical weekend multiplier by day of week (Fri/Sat/Sun dominate).
  double get dailyBoxOfficeWeight => switch (dayOfWeek) {
        1 => 0.085, // Mon
        2 => 0.095, // Tue (Discount Tuesday lift!)
        3 => 0.080, // Wed
        4 => 0.095, // Thu (previews)
        5 => 0.215, // Fri
        6 => 0.245, // Sat
        7 => 0.185, // Sun
        _ => 0.143,
      };

  /// OTT viewing weight by day of week (weekends + evenings slightly higher).
  double get dailyStreamingWeight => switch (dayOfWeek) {
        1 => 0.125,
        2 => 0.125,
        3 => 0.130,
        4 => 0.135,
        5 => 0.155,
        6 => 0.170,
        7 => 0.160,
        _ => 0.143,
      };

  /// Holiday season corridor (global peak theatrical + streaming demand).
  String? get globalHoliday {
    if (month == 12 && dayOfMonth >= 18) return 'Year-End Holidays';
    if (month == 11 && dayOfMonth >= 22 && dayOfMonth <= 30) {
      return 'Thanksgiving Corridor';
    }
    if (month == 1 && dayOfMonth <= 3) return 'New Year Week';
    if (month == 7 && dayOfMonth >= 1 && dayOfMonth <= 7) {
      return 'Summer Tentpole Peak';
    }
    return null;
  }

  /// Market-specific holiday multiplier boost.
  double holidayBoostForMarket(String marketId) {
    var boost = 1.0;
    if (month == 12 && dayOfMonth >= 18) boost = 1.28;
    if (month == 11 && dayOfMonth >= 22 && dayOfMonth <= 30) {
      boost = marketId == 'us_ca' ? 1.30 : 1.08;
    }
    if (month == 1 && dayOfMonth <= 3) boost = 1.18;
    if (month == 2 && dayOfMonth <= 16) {
      if (marketId == 'china' || marketId == 'se_asia' || marketId == 'south_korea') {
        boost = 1.35; // Lunar New Year
      }
    }
    if (month == 10 && dayOfMonth >= 18 && dayOfMonth <= 31) {
      if (marketId == 'india') boost = 1.36; // Diwali
      if (marketId == 'middle_east') boost = 1.12;
    }
    if (month == 4 && dayOfMonth >= 1 && dayOfMonth <= 10) {
      if (marketId == 'middle_east' || marketId == 'se_asia') {
        boost = 1.22; // Eid festive window
      }
      if (marketId == 'india') boost = 1.18;
    }
    if (month == 5 && dayOfMonth <= 7 && marketId == 'japan') {
      boost = 1.28; // Golden Week
    }
    if (month == 8 && dayOfMonth >= 11 && dayOfMonth <= 18 && marketId == 'india') {
      boost = 1.20; // Independence Day weekend
    }
    return boost;
  }

  /// Seasonal theatrical index across the year (matching Box Office reality).
  double get seasonalIndex {
    const monthly = [
      0.84, 0.86, 0.96, 1.00, 1.18, 1.22,
      1.24, 1.00, 0.86, 1.04, 1.22, 1.32,
    ];
    return monthly[month - 1];
  }
}

class GameCalendar {
  GameCalendar({this.startYear = 2025, int dayIndex = 1})
      : _dayIndex = dayIndex < 1 ? 1 : dayIndex {
    _current = resolve(_dayIndex);
  }

  static const List<String> monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static const List<String> weekdayNames = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  final int startYear;
  int _dayIndex;
  late GameDate _current;

  int get dayIndex => _dayIndex;
  GameDate get current => _current;
  int get year => _current.year;
  int get weekIndex => _current.weekIndex;
  int get elapsedYears => _current.year - startYear;

  static bool isLeapYear(int year) =>
      (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);

  static int daysInYear(int year) => isLeapYear(year) ? 366 : 365;

  static int daysInMonth(int year, int month) {
    const lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && isLeapYear(year)) return 29;
    return lengths[(month - 1).clamp(0, 11)];
  }

  /// Resolves a 1-based simulation [dayIndex] to a [GameDate].
  /// Assumes Jan 1 of startYear starts on a Wednesday (matching 2025) offset by year.
  GameDate resolve(int dayIndex) {
    final safeDay = dayIndex < 1 ? 1 : dayIndex;
    var remaining = safeDay - 1;
    var yr = startYear;
    while (true) {
      final diy = daysInYear(yr);
      if (remaining < diy) break;
      remaining -= diy;
      yr++;
    }
    final doy = remaining + 1;
    var m = 1;
    var remMonth = remaining;
    while (m < 12) {
      final dim = daysInMonth(yr, m);
      if (remMonth < dim) break;
      remMonth -= dim;
      m++;
    }
    final dom = remMonth + 1;
    // Exact Gregorian weekday for Jan 1 of startYear (0=Sun..6=Sat -> 1=Mon..7=Sun).
    final py = startYear - 1;
    final jan1Gauss = (1 + 5 * (py % 4) + 4 * (py % 100) + 6 * (py % 400)) % 7;
    final jan1Dow = jan1Gauss == 0 ? 7 : jan1Gauss;
    final dow = ((jan1Dow - 1 + safeDay - 1) % 7) + 1;
    final weekIdx = ((jan1Dow - 1 + safeDay - 1) ~/ 7) + 1;
    final weekOfYr = ((doy - 1) ~/ 7) + 1;
    final q = ((m - 1) ~/ 3) + 1;
    return GameDate(
      dayIndex: safeDay,
      year: yr,
      month: m,
      dayOfMonth: dom,
      dayOfYear: doy,
      dayOfWeek: dow,
      weekIndex: weekIdx,
      weekOfYear: weekOfYr,
      quarter: q,
    );
  }

  GameDate advanceOneDay() {
    _dayIndex++;
    _current = resolve(_dayIndex);
    return _current;
  }

  /// Finds the nearest upcoming Friday on or after [fromDay].
  int nextFridayOnOrAfter(int fromDay) {
    var d = fromDay < _dayIndex ? _dayIndex : fromDay;
    while (resolve(d).dayOfWeek != 5) {
      d++;
    }
    return d;
  }

  /// Converts a (year, month, dayOfMonth) tuple to simulation dayIndex.
  int dayIndexFor(int year, int month, int dayOfMonth) {
    if (year < startYear) return 1;
    var days = 0;
    for (var y = startYear; y < year; y++) {
      days += daysInYear(y);
    }
    for (var m = 1; m < month.clamp(1, 12); m++) {
      days += daysInMonth(year, m);
    }
    days += dayOfMonth.clamp(1, daysInMonth(year, month.clamp(1, 12)));
    return days;
  }

  Map<String, dynamic> toJson() => {
        'startYear': startYear,
        'dayIndex': _dayIndex,
      };

  factory GameCalendar.fromJson(Map<String, dynamic> j) {
    final sy = j['startYear'] is num ? (j['startYear'] as num).toInt() : 2025;
    final di = j['dayIndex'] is num ? (j['dayIndex'] as num).toInt() : 1;
    return GameCalendar(startYear: sy, dayIndex: di);
  }
}
