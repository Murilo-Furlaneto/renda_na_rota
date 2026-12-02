enum GoalPeriod { day, week, month }

extension GoalPeriodRange on GoalPeriod {
  DateTime startFor(DateTime date) => switch (this) {
    GoalPeriod.day => DateTime(date.year, date.month, date.day),
    GoalPeriod.week => DateTime(
      date.year,
      date.month,
      date.day - (date.weekday - DateTime.monday),
    ),
    GoalPeriod.month => DateTime(date.year, date.month),
  };

  DateTime endExclusiveFor(DateTime date) => switch (this) {
    GoalPeriod.day => startFor(date).add(const Duration(days: 1)),
    GoalPeriod.week => startFor(date).add(const Duration(days: 7)),
    GoalPeriod.month => DateTime(date.year, date.month + 1),
  };

  String get label => switch (this) {
    GoalPeriod.day => 'Diária',
    GoalPeriod.week => 'Semanal',
    GoalPeriod.month => 'Mensal',
  };
}
