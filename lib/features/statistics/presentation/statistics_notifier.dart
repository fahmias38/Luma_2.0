import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/statistics_repository.dart';

class StatisticsState {
  const StatisticsState({
    required this.currentDate,
    this.data,
  });

  final DateTime currentDate;
  final StatisticsData? data;

  StatisticsState copyWith({
    DateTime? currentDate,
    StatisticsData? data,
  }) {
    return StatisticsState(
      currentDate: currentDate ?? this.currentDate,
      data: data ?? this.data,
    );
  }
}

class StatisticsNotifier extends Notifier<StatisticsState> {
  StatisticsRepository get _repository => ref.read(statisticsRepositoryProvider);

  @override
  StatisticsState build() {
    final now = DateTime.now();
    // Default to current month
    Future.microtask(() => _loadData(now.year, now.month));
    return StatisticsState(currentDate: now);
  }

  void previousMonth() {
    final newDate = DateTime(state.currentDate.year, state.currentDate.month - 1);
    state = state.copyWith(currentDate: newDate);
    _loadData(newDate.year, newDate.month);
  }

  void nextMonth() {
    final newDate = DateTime(state.currentDate.year, state.currentDate.month + 1);
    state = state.copyWith(currentDate: newDate);
    _loadData(newDate.year, newDate.month);
  }

  void _loadData(int year, int month) {
    final data = _repository.getStatisticsForMonth(year, month);
    state = state.copyWith(data: data);
  }
}

final statisticsNotifierProvider =
    NotifierProvider<StatisticsNotifier, StatisticsState>(StatisticsNotifier.new);
