import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';

enum DashboardPeriod { month, all }

class DashboardState {
  DashboardState._internal({
    required this.period,
    required this.data,
    required this.isLoading,
    required this.isSuccess,
    required this.isError,
  });

  factory DashboardState.loading({required DashboardPeriod period}) =>
      _DashboardState(period: period, data: null, isLoading: true, isSuccess: false, isError: false);

  factory DashboardState.success({required DashboardPeriod period, required DashboardData data}) =>
      _DashboardState(period: period, data: data, isLoading: false, isSuccess: true, isError: false);

  factory DashboardState.error({required DashboardPeriod period, required String message}) =>
      _DashboardState(period: period, data: null, isLoading: false, isSuccess: false, isError: true);

  factory DashboardState.initial({required DashboardPeriod period}) =>
      DashboardState.loading(period: period);

  final DashboardPeriod period;
  final DashboardData? data;
  final bool isLoading;
  final bool isSuccess;
  final bool isError;

  DashboardState copyWith({
    DashboardPeriod? period,
    DashboardData? data,
    bool? isLoading,
    bool? isSuccess,
    bool? isError,
  }) =>
      _DashboardState(
        period: period ?? this.period,
        data: data ?? this.data,
        isLoading: isLoading ?? this.isLoading,
        isSuccess: isSuccess ?? this.isSuccess,
        isError: isError ?? this.isError,
      );
}

class _DashboardState extends DashboardState {
  _DashboardState({
    required super.period,
    required super.data,
    required super.isLoading,
    required super.isSuccess,
    required super.isError,
  }) : super._internal();
}

class DashboardNotifier extends Notifier<DashboardState> {
  StreamSubscription<DashboardData>? _subscription;

  DashboardRepository get _repository => ref.read(dashboardRepositoryProvider);

  @override
  DashboardState build() {
    // Set initial loading state
    state = DashboardState.loading(period: DashboardPeriod.month);
    
    // Get initial data synchronously for immediate UI display
    // This prevents the "loading forever" issue by providing data right away
    final initialData = _repository.getInitialData(currentMonthOnly: true);
    
    // Update state with initial data, transition to success
    state = state.copyWith(data: initialData, isLoading: false, isSuccess: true);
    
    // Start listening to reactive stream for updates
    _listenToData(DashboardPeriod.month);
    
    ref.onDispose(() {
      _subscription?.cancel();
    });

    return state;
  }

  void setPeriod(DashboardPeriod period) {
    if (state.period == period) return;
    final data = _repository.getInitialData(
      currentMonthOnly: period == DashboardPeriod.month,
    );
    state = state.copyWith(
      period: period,
      data: data,
      isLoading: false,
      isSuccess: true,
    );
    _listenToData(period);
  }

  void refresh() {
    final data = _repository.getInitialData(
      currentMonthOnly: state.period == DashboardPeriod.month,
    );
    state = state.copyWith(data: data, isLoading: false, isSuccess: true);
    _repository.syncAllRemotes();
  }

  void _listenToData(DashboardPeriod period) {
    _subscription?.cancel();
    _subscription = _repository
        .watchDashboardData(currentMonthOnly: period == DashboardPeriod.month)
        .listen((data) {
      // Update state with new data from stream
      state = state.copyWith(data: data, isLoading: false, isSuccess: true);
    }, onError: (error) {
      // Handle stream errors gracefully - keep current data or show stale data
      state = state.copyWith(isError: true);
    });
  }
}

final dashboardNotifierProvider =
    NotifierProvider<DashboardNotifier, DashboardState>(DashboardNotifier.new);