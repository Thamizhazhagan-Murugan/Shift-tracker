import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:flutter/services.dart';

import '../models/settings.dart';
import '../models/shift.dart';
import '../services/repository.dart';
import '../services/widget_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/punch.dart';
import '../widgets/entrance.dart';
import '../widgets/glass.dart';
import '../widgets/glass_tab_bar.dart';
import '../widgets/tab_transition.dart';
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

class _RootScreenState extends State<RootScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  static const Duration _toastDuration = Duration(seconds: 5);

  /// Screen-reader users need longer to reach the Undo button.
  static const Duration _toastDurationAssisted = Duration(seconds: 12);
  static const Duration _toastEnter = Duration(milliseconds: 250);
  static const Duration _toastExit = Duration(milliseconds: 150);
  static const double _toastGap = 12;

  /// Smallest gap between the tab bar and the bottom of the screen.
  static const double _barMargin = 12;
  static const double _barSideMargin = 24;
  static const double _toolbarButtonInset = 12;
  static const int _trackTab = 0;
  static const int _calendarTab = 1;
  static const List<GlassTabItem> _tabItems = [
    GlassTabItem(
      icon: CupertinoIcons.clock,
      activeIcon: CupertinoIcons.clock_fill,
      label: 'Track',
    ),
    GlassTabItem(
      icon: CupertinoIcons.calendar,
      activeIcon: CupertinoIcons.calendar,
      label: 'Calendar',
    ),
    GlassTabItem(
      icon: CupertinoIcons.chart_bar,
      activeIcon: CupertinoIcons.chart_bar_fill,
      label: 'Trends',
    ),
  ];

  // Launch timeline for the glass controls. The Track tab has its own parts.
  static const Duration _barStart = Duration(milliseconds: 140);
  static const Duration _barLength = Duration(milliseconds: 560);
  static const double _barRise = 40;
  static const Duration _gearStart = Duration(milliseconds: 120);
  static const Duration _gearLength = Duration(milliseconds: 400);

  /// Plays once when the app opens.
  late final AnimationController _launch =
      AnimationController(vsync: this, duration: AppMotion.launch);
  bool _launchStarted = false;

  int _tab = _trackTab;

  /// Tabs are built the first time they are opened, then kept alive.
  final Set<int> _openedTabs = {_trackTab};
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
    // Refresh when the app is reopened: the widget may have punched meanwhile.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_launchStarted) return;
    _launchStarted = true;
    // With Reduce Motion on, the screen simply appears.
    if (MediaQuery.disableAnimationsOf(context)) {
      _launch.value = 1;
    } else {
      _launch.forward();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _toastTimer?.cancel();
    _launch.dispose();
    super.dispose();
  }

  /// Brings a glass control in during launch. The glass dissolves in through
  /// [LiquidGlassVisibility], since an opacity widget cannot fade glass.
  Widget _glassEntrance({
    required Duration start,
    required Duration length,
    required Widget child,
    double rise = 0,
  }) {
    return AnimatedBuilder(
      animation: _launch,
      builder: (context, inner) => LiquidGlassVisibility(
        visibility: Entrance.progress(_launch, start, length),
        child: inner!,
      ),
      child: Entrance(
        animation: _launch,
        start: start,
        length: length,
        rise: rise,
        fade: false,
        curve: AppMotion.easeDrawer,
        child: child,
      ),
    );
  }

  void _selectTab(int index) {
    if (index == _tab) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tab = index;
      _openedTabs.add(index);
    });
  }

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
          launch: _launch,
          onPunch: _togglePunch,
          onEditShift: _editShift,
          onAddShift: () => _editShift(null),
          onPrevPeriod: () => setState(() => _periodOffset--),
          onNextPeriod: _periodOffset < 0
              ? () => setState(() => _periodOffset++)
              : null,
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

  /// Fades and slides the toast in. The glass itself is dissolved with
  /// [LiquidGlassVisibility], because an opacity widget only fades what is
  /// drawn on the glass, not the glass.
  Widget _toastTransition(Widget child, Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, inner) => LiquidGlassVisibility(
        visibility: animation.value.clamp(0.0, 1.0).toDouble(),
        child: inner!,
      ),
      child: FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final toast = _toast;
    final barBottom = math.max(media.padding.bottom, _barMargin);
    // Tabs treat the floating bar as part of the bottom inset, so their own
    // content and the punch button stay clear of it.
    final reserved = barBottom + GlassTabBar.height;
    final double aboveButton =
        _tab == _trackTab ? punchButtonHeight + _toastGap : 0;
    final toastBottom = reserved + _toastGap + aboveButton;

    return Stack(
      fit: StackFit.expand,
      children: [
        MediaQuery(
          data: media.copyWith(
            padding: media.padding.copyWith(bottom: reserved),
          ),
          child: TabTransition(
            index: _tab,
            opened: _openedTabs,
            style: _settings.tabMotion,
            speed: _settings.tabSpeed,
            builder: _buildTab,
          ),
        ),
        // Every glass control lives in this one layer, above the content it
        // refracts: the tab bar, the settings button and the undo message.
        GlassHost(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_tab == _trackTab)
                Positioned(
                  top: media.padding.top,
                  right: _toolbarButtonInset,
                  child: _glassEntrance(
                    start: _gearStart,
                    length: _gearLength,
                    child: GlassIconButton(
                      icon: CupertinoIcons.gear,
                      label: 'Settings',
                      onPressed: _openSettings,
                    ),
                  ),
                ),
              Positioned(
                left: pagePadding,
                right: pagePadding,
                bottom: toastBottom,
                child: AnimatedSwitcher(
                  duration:
                      media.disableAnimations ? Duration.zero : _toastEnter,
                  reverseDuration:
                      media.disableAnimations ? Duration.zero : _toastExit,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOut,
                  transitionBuilder: _toastTransition,
                  child: toast == null
                      ? const SizedBox.shrink()
                      : UndoToast(
                          key: ValueKey(toast.id),
                          message: toast.message,
                          onUndo: toast.onUndo == null ? null : _undo,
                        ),
                ),
              ),
              Positioned(
                left: _barSideMargin,
                right: _barSideMargin,
                bottom: barBottom,
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: GlassTabBar.maxWidth),
                    child: _glassEntrance(
                      start: _barStart,
                      length: _barLength,
                      rise: _barRise,
                      child: GlassTabBar(
                        items: _tabItems,
                        currentIndex: _tab,
                        onTap: _selectTab,
                        speed: _settings.tabSpeed.factor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
