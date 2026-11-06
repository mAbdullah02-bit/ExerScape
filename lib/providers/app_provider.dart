import 'package:flutter/material.dart';
import '../models/workout_session.dart';
import '../models/user_profile.dart';
import '../models/goal.dart';
import '../models/analytics_data.dart';
import '../repositories/mock_repository.dart';

/// Central app-level state provider
class AppProvider extends ChangeNotifier {
  final MockRepository _repo = MockRepository.instance;

  // --- User ---
  late UserProfile _user;
  UserProfile get user => _user;

  // --- Sessions ---
  late List<WorkoutSession> _sessions;
  List<WorkoutSession> get allSessions => _sessions;
  List<WorkoutSession> get recentSessions => _sessions.take(4).toList();
  WorkoutSession get latestSession => _sessions.first;

  // --- Goals ---
  late List<Goal> _goals;
  List<Goal> get weeklyGoals => _goals;

  // --- Analytics ---
  late AnalyticsSummary _analytics;
  AnalyticsSummary get analytics => _analytics;

  // --- History filters ---
  String _historyFilter = 'All'; // All, Week, Month, Year
  String get historyFilter => _historyFilter;
  bool _showHighIntensityOnly = false;
  bool get showHighIntensityOnly => _showHighIntensityOnly;

  List<WorkoutSession> get filteredSessions {
    var list = _sessions;
    if (_showHighIntensityOnly) {
      list = list.where((s) => s.dominantIntensity == IntensityLevel.high).toList();
    }
    if (_historyFilter != 'All') {
      final now = DateTime.now();
      list = list.where((s) {
        switch (_historyFilter) {
          case 'Week':
            return now.difference(s.dateTime).inDays <= 7;
          case 'Month':
            return now.difference(s.dateTime).inDays <= 30;
          case 'Year':
            return now.difference(s.dateTime).inDays <= 365;
          default:
            return true;
        }
      }).toList();
    }
    return list;
  }

  // --- Settings ---
  bool _isDarkMode = true;
  bool get isDarkMode => _isDarkMode;
  String _selectedUnit = 'Metric'; // Metric / Imperial
  String get selectedUnit => _selectedUnit;
  bool _pushNotifications = true;
  bool get pushNotifications => _pushNotifications;

  // --- Navigation ---
  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  AppProvider() {
    _initialize();
  }

  void _initialize() {
    _user = _repo.currentUser;
    _sessions = _repo.allSessions;
    _goals = _repo.weeklyGoals;
    _analytics = _repo.weeklyAnalytics;
  }

  void setTabIndex(int index) {
    if (_currentTabIndex != index) {
      _currentTabIndex = index;
      notifyListeners();
    }
  }

  void setHistoryFilter(String filter) {
    if (_historyFilter != filter) {
      _historyFilter = filter;
      notifyListeners();
    }
  }

  void toggleHighIntensityFilter() {
    _showHighIntensityOnly = !_showHighIntensityOnly;
    notifyListeners();
  }

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  void togglePushNotifications() {
    _pushNotifications = !_pushNotifications;
    notifyListeners();
  }

  void setUnit(String unit) {
    if (_selectedUnit != unit) {
      _selectedUnit = unit;
      notifyListeners();
    }
  }

  void updateGoalTarget(String goalId, double newTarget) {
    _goals = _goals.map((g) {
      if (g.id == goalId) {
        return Goal(
          id: g.id,
          type: g.type,
          label: g.label,
          unit: g.unit,
          target: newTarget,
          current: g.current,
          iconPath: g.iconPath,
        );
      }
      return g;
    }).toList();
    notifyListeners();
  }
}
