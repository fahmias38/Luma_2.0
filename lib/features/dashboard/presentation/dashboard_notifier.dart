import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';

enum DashboardPeriod { month, all }

class DashboardState {
  const DashboardState({
    this.period = DashboardPeriod.month,
    this.data,
  });

  final DashboardPeriod period;
  final DashboardData? data;

  DashboardState copyWith({
    DashboardPeriod? period,
    DashboardData? data,
  }) {
    return DashboardState(
      period: period ?? this.period,
      data: data ?? this.data,
    );
  }
}

class DashboardNotifier extends Notifier<DashboardState> {
  StreamSubscription<DashboardData>? _subscription;

  DashboardRepository get _repository => ref.read(dashboardRepositoryProvider);

  @override
  DashboardState build() {
    _repository.syncAllRemotes();
    
    // Start listening immediately
    _listenToData(DashboardPeriod.month);
    
    ref.onDispose(() {
      _subscription?.cancel();
    });

    return const DashboardState();
  }

  void setPeriod(DashboardPeriod period) {
    if (state.period == period) return;
    state = state.copyWith(period: period);
    _listenToData(period);
  }

  void _listenToData(DashboardPeriod period) {
    _subscription?.cancel();
    _subscription = _repository
        .watchDashboardData(currentMonthOnly: period == DashboardPeriod.month)
        .listen((data) {
      state = state.copyWith(data: data);
    });
  }
}

final dashboardNotifierProvider =
    NotifierProvider<DashboardNotifier, DashboardState>(DashboardNotifier.new);
