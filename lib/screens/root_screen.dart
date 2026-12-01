import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../models/settings.dart';
import '../models/shift.dart';
import '../services/repository.dart';
import '../services/widget_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/punch.dart';
import '../widgets/undo_toast.dart';
import 'calendar_tab.dart';
import 'settings_sheet.dart';
import 'shift_edit_sheet.dart';
import 'track_tab.dart';
import 'trends_tab.dart';

/// A message shown above the tab bar, with an optional way to undo.
class _Toast {
  final int id;
  final String message;
  final VoidCallback? onUndo;

  const _Toast(this.id, this.message, this.onUndo);
}

/// Owns the shared shift/settings state and hosts the three tabs.
class RootScreen extends StatefulWidget {
  final Repository repository;

  const RootScreen({super.key, required this.repository});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> with WidgetsBindingObserver {
  static const Duration _toastDuration = Duration(seconds: 5);

  /// Screen-reader users need longer to reach the Undo button.
  static const Duration _toastDurationAssisted = Duration(seconds: 12);
  static const Duration _toastEnter = Duration(milliseconds: 250);
  static const Duration _toastExit = Duration(milliseconds: 150);
  static const double _toastGap = 12;
  static const int _trackTab = 0;
  static const int _calendarTab = 1;

  final CupertinoTabController _tabs = CupertinoTabController();
  late List<Shift> _shifts;
  late Settings _settings;
  int _periodOffset = 0;
  _Toast? _toast;
  Timer? _toastTimer;
  int _toastCount = 0;

  @override
  void initState() {
    super.initState();
    _shifts = widget.repository.loadShifts();
    _settings = widget.repository.loadSettings();
    // The toast sits higher on the Track tab, above the punch button.
    _tabs.addListener(_onTabChanged);
    // Refresh when the app is reopened: the widget may have punched meanwhile.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _toastTimer?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _onTabChanged() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    widget.repository.reload().then((fresh) {
      if (!mounted) return;
      setState(() => _shifts = fresh);
      WidgetService.sync(fresh, _settings.roundingMinutes);
    });
  }

  /// Replaces the shift list, saves it and updates the home-screen widget.
  void _commit(List<Shift> next) {
    setState(() => _shifts = next);
    widget.repository.saveShifts(next).catchError((Object _) {
      if (mounted) _showToast('Could not save. Check your storage space.');
    });
    WidgetService.sync(next, _settings.roundingMinutes);
  }

  void _showToast(String message, [VoidCallback? onUndo]) {
    _toastTimer?.cancel();
    setState(() => _toast = _Toast(++_toastCount, message, onUndo));
    final duration = MediaQuery.accessibleNavigationOf(context)
        ? _toastDurationAssisted
        : _toastDuration;
    _toastTimer = Timer(duration, () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _undo() {
    final toast = _toast;
    if (toast == null) return;
    _toastTimer?.cancel();
    setState(() => _toast = null);
    toast.onUndo?.call();
  }

  void _togglePunch() {
    final now = DateTime.now();
    final active = activeShift(_shifts);
    HapticFeedback.mediumImpact();
    if (active != null) {
      final id = active.id;
      _commit(punchOut(_shifts, now));
      _showToast('Punched out at ${fmtClock(now)}',
          () => _commit(reopenShift(_shifts, id)));
      return;
    }
    final next = punchIn(_shifts, now);
    final id = next.last.id;
    setState(() => _periodOffset = 0);
    _commit(next);
    _showToast('Punched in at ${fmtClock(now)}',
        () => _commit(removeShift(_shifts, id)));
  }

  Future<void> _openSettings() async {
    final updated = await showCupertinoModalPopup<Settings>(
      context: context,
      builder: (_) => SettingsSheet(settings: _settings),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _settings = updated;
      _periodOffset = 0;
    });
    await widget.repository.saveSettings(updated);
    WidgetService.sync(_shifts, updated.roundingMinutes);
  }

  /// Edit an existing shift, or add a new one ([existing] null). When
  /// [initialDay] is given (from the calendar), a new shift starts that day.
  Future<void> _editShift(Shift? existing, {DateTime? initialDay}) async {
    final result = await showCupertinoModalPopup<ShiftEditResult>(
      context: context,
      builder: (_) => ShiftEditSheet(shift: existing, initialDay: initialDay),
    );
    if (result == null || !mounted) return;
    if (existing == null) {
      if (result.deleted) return;
      _commit([
        ..._shifts,
        Shift(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          start: result.start,
          end: result.end,
          note: result.note,
        ),
      ]);
      return;
    }
    if (result.deleted) {
      _commit(removeShift(_shifts, existing.id));
      _showToast('Shift deleted', () => _commit([..._shifts, existing]));
      return;
    }
    _commit(replaceShift(
      _shifts,
      Shift(
        id: existing.id,
        start: result.start,
        end: result.end,
        note: result.note,
      ),
    ));
  }

  Widget _buildTab(BuildContext context, int index) {
    switch (index) {
      case _trackTab:
        return TrackTab(
          shifts: _shifts,
          settings: _settings,
          periodOffset: _periodOffset,
          onPunch: _togglePunch,
          onEditShift: _editShift,
          onAddShift: () => _editShift(null),
          onPrevPeriod: () => setState(() => _periodOffset--),
          onNextPeriod: _periodOffset < 0
              ? () => setState(() => _periodOffset++)
              : null,
          onOpenSettings: _openSettings,
        );
      case _calendarTab:
        return CalendarTab(
          shifts: _shifts,
          rounding: _settings.roundingMinutes,
          onEditShift: _editShift,
          onAddOnDay: (day) => _editShift(null, initialDay: day),
        );
      default:
        return TrendsTab(
          shifts: _shifts,
          rounding: _settings.roundingMinutes,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final toast = _toast;
    final double aboveButton =
        _tabs.index == _trackTab ? punchButtonHeight + _toastGap : 0;
    final toastBottom =
        media.padding.bottom + tabBarHeight + _toastGap + aboveButton;

    return Stack(
      fit: StackFit.expand,
      children: [
        CupertinoTabScaffold(
          controller: _tabs,
          tabBar: CupertinoTabBar(
            // With Increase Contrast on, the bar is solid instead of glass.
            backgroundColor: media.highContrast
                ? CupertinoColors.systemBackground.resolveFrom(context)
                : null,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.clock),
                activeIcon: Icon(CupertinoIcons.clock_fill),
                label: 'Track',
              ),
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.calendar),
                label: 'Calendar',
              ),
              BottomNavigationBarItem(
                icon: Icon(CupertinoIcons.chart_bar),
                activeIcon: Icon(CupertinoIcons.chart_bar_fill),
                label: 'Trends',
              ),
            ],
          ),
          tabBuilder: _buildTab,
        ),
        Positioned(
          left: pagePadding,
          right: pagePadding,
          bottom: toastBottom,
          child: AnimatedSwitcher(
            duration: media.disableAnimations ? Duration.zero : _toastEnter,
            reverseDuration:
                media.disableAnimations ? Duration.zero : _toastExit,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOut,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: toast == null
                ? const SizedBox.shrink()
                : UndoToast(
                    key: ValueKey(toast.id),
                    message: toast.message,
                    onUndo: toast.onUndo == null ? null : _undo,
                  ),
          ),
        ),
      ],
    );
  }
}
