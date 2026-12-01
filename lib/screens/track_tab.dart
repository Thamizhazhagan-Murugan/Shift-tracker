import 'dart:async';

import 'package:flutter/cupertino.dart';

import '../models/settings.dart';
import '../models/shift.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../utils/period_summary.dart';
import '../utils/punch.dart';
import '../utils/time_utils.dart';
import '../widgets/app_nav_bar.dart';
import '../widgets/directional_switcher.dart';
import '../widgets/entrance.dart';
import '../widgets/glow_pulse.dart';
import '../widgets/group_card.dart';
import '../widgets/pressable.dart';
import '../widgets/shift_list.dart';

/// The "Track" tab: live status, the pay-period summary, the shift list and
/// the punch button, which stays in reach at the bottom.
class TrackTab extends StatefulWidget {
  final List<Shift> shifts;
  final Settings settings;
  final int periodOffset;

  /// The app's launch animation. Each part of this tab enters on its own
  /// slice of it: the clock first, then the card, the list and the button.
  final Animation<double> launch;
  final VoidCallback onPunch;
  final void Function(Shift) onEditShift;
  final VoidCallback onAddShift;
  final VoidCallback onPrevPeriod;
  final VoidCallback? onNextPeriod;

  const TrackTab({
    super.key,
    required this.shifts,
    required this.settings,
    required this.periodOffset,
    required this.launch,
    required this.onPunch,
    required this.onEditShift,
    required this.onAddShift,
    required this.onPrevPeriod,
    required this.onNextPeriod,
  });

  @override
  State<TrackTab> createState() => _TrackTabState();
}

class _TrackTabState extends State<TrackTab> {
  static const Duration _tick = Duration(seconds: 1);
  static const double _buttonGap = 12;

  // Launch timeline. Gaps shrink and distances get shorter down the screen.
  static const Duration _statusLength = Duration(milliseconds: 520);
  static const Duration _cardStart = Duration(milliseconds: 80);
  static const Duration _cardLength = Duration(milliseconds: 480);
  static const Duration _listStart = Duration(milliseconds: 140);
  static const Duration _listLength = Duration(milliseconds: 460);
  static const Duration _buttonStart = Duration(milliseconds: 200);
  static const Duration _buttonLength = Duration(milliseconds: 520);

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Redraw once a second so the running clock stays live while clocked in.
    _ticker = Timer.periodic(_tick, (_) {
      if (mounted && activeShift(widget.shifts) != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final now = DateTime.now();
    final settings = widget.settings;
    final active = activeShift(widget.shifts);
    final period =
        viewedPeriod(settings.periodStart, widget.periodOffset, now: now);
    final summary = summarizePeriod(widget.shifts, period,
        settings.roundingMinutes, settings.targetHours,
        now: now);
    final inPeriod = shiftsStartingIn(widget.shifts, period.start, period.end);
    final todayHours =
        hoursOnDay(widget.shifts, now, settings.roundingMinutes, now: now);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final buttonArea = bottomInset + punchButtonHeight + _buttonGap * 2;

    return CupertinoPageScaffold(
      backgroundColor: colors.background,
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // The settings button floats above this bar on the glass layer.
              const AppNavBar(title: 'Shift Tracker'),
              SliverToBoxAdapter(
                child: Entrance(
                  animation: widget.launch,
                  start: Duration.zero,
                  length: _statusLength,
                  rise: 14,
                  child: _StatusHeader(
                    active: active,
                    now: now,
                    todayHours: todayHours,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Entrance(
                  animation: widget.launch,
                  start: _cardStart,
                  length: _cardLength,
                  rise: 10,
                  child: _PeriodCard(
                  launch: widget.launch,
                  period: period,
                  summary: summary,
                  isCurrent: widget.periodOffset == 0,
                  clockRunning: active != null && widget.periodOffset == 0,
                  position: widget.periodOffset,
                  onPrev: widget.onPrevPeriod,
                  onNext: widget.onNextPeriod,
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Entrance(
                  animation: widget.launch,
                  start: _listStart,
                  length: _listLength,
                  rise: 8,
                  child: SectionHeader(
                    title: 'Shifts',
                    trailing: CupertinoButton(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size.square(minTouchTarget),
                      onPressed: widget.onAddShift,
                      child: const Text('Add shift'),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Entrance(
                  animation: widget.launch,
                  start: _listStart,
                  length: _listLength,
                  rise: 8,
                  child: DirectionalSwitcher(
                  position: widget.periodOffset,
                  child: ShiftList(
                    shifts: inPeriod,
                    rounding: settings.roundingMinutes,
                    now: now,
                    emptyText:
                        'No shifts in this pay period. Punch in, or add one '
                        'you missed.',
                    onTap: widget.onEditShift,
                  ),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: SizedBox(height: buttonArea + 16)),
            ],
          ),
          Positioned(
            left: pagePadding,
            right: pagePadding,
            bottom: bottomInset + _buttonGap,
            child: Entrance(
              animation: widget.launch,
              start: _buttonStart,
              length: _buttonLength,
              rise: 24,
              scaleFrom: 0.96,
              child: _PunchButton(
                clockedIn: active != null,
                onPressed: widget.onPunch,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusHeader extends StatelessWidget {
  final Shift? active;
  final DateTime now;
  final double todayHours;

  const _StatusHeader({
    required this.active,
    required this.now,
    required this.todayHours,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shift = active;
    final clockedIn = shift != null;
    final String status;
    final String big;
    final String caption;
    // Spoken form of the running clock for screen readers.
    final String? spoken;
    if (shift != null) {
      final elapsed = now.difference(shift.start);
      status = 'On the clock since ${fmtClock(shift.start)}';
      big = fmtTimer(elapsed);
      spoken = '${elapsed.inHours} hours ${elapsed.inMinutes % 60} minutes '
          'on the clock';
      caption = '${fmtHours(todayHours)} hours today';
    } else {
      status = 'Off the clock';
      big = fmtHours(todayHours);
      caption = 'hours worked today';
      spoken = null;
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      // Crossfades when the punch state changes. The running clock keeps the
      // same key from second to second, so its ticks never animate.
      child: AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : AppMotion.standard,
        reverseDuration: reduceMotion ? Duration.zero : AppMotion.exit,
        switchInCurve: AppMotion.easeOut,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          children: [...previous, if (current != null) current],
        ),
        child: SizedBox(
          key: ValueKey<bool>(clockedIn),
          width: double.infinity,
          child: _statusContent(colors, clockedIn, status, big, caption, spoken),
        ),
      ),
    );
  }

  Widget _statusContent(
    AppColors colors,
    bool clockedIn,
    String status,
    String big,
    String caption,
    String? spoken,
  ) {
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatusLight(on: clockedIn),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  status,
                  style: TextStyle(
                    color: clockedIn ? colors.label : colors.secondaryLabel,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            label: spoken,
            excludeSemantics: spoken != null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                big,
                maxLines: 1,
                style: TextStyle(
                  color: clockedIn ? colors.label : colors.secondaryLabel,
                  fontSize: 80,
                  height: 1.05,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -1.5,
                  fontFeatures: tabularFigures,
                ),
              ),
            ),
          ),
          Text(
            caption,
            style: TextStyle(
              color: colors.secondaryLabel,
              fontSize: 15,
              fontFeatures: tabularFigures,
            ),
          ),
        ],
    );
  }
}

class _PeriodCard extends StatelessWidget {
  final Animation<double> launch;
  final PayPeriod period;
  final PeriodSummary summary;
  final bool isCurrent;

  /// True when a shift is running in the period shown.
  final bool clockRunning;

  /// Which period this is, counted from the current one (0, -1, -2...).
  final int position;
  final VoidCallback onPrev;
  final VoidCallback? onNext;

  const _PeriodCard({
    required this.launch,
    required this.period,
    required this.summary,
    required this.isCurrent,
    required this.clockRunning,
    required this.position,
    required this.onPrev,
    required this.onNext,
  });

  String get _progressText {
    final target = summary.targetHours;
    return summary.isOverTarget
        ? 'hours, ${fmtHours(-summary.remaining)} over your $target'
        : 'of $target hours, ${fmtHours(summary.remaining)} to go';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GroupCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DirectionalSwitcher(
                  position: position,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCurrent ? 'This pay period' : 'Pay period',
                        style: TextStyle(
                          color: colors.label,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${fmtShortDate(period.start)} to '
                        '${fmtShortDate(period.lastDay)}',
                        style: TextStyle(
                          color: colors.secondaryLabel,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconAction(
                icon: CupertinoIcons.chevron_left,
                label: 'Previous pay period',
                onPressed: onPrev,
              ),
              IconAction(
                icon: CupertinoIcons.chevron_right,
                label: 'Next pay period',
                onPressed: onNext,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The numbers slide with the arrows: left for an earlier period,
          // right for a later one.
          DirectionalSwitcher(
            position: position,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fmtHours(summary.total),
                  style: TextStyle(
                    color: colors.label,
                    fontSize: 44,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    fontFeatures: tabularFigures,
                  ),
                ),
                Text(
                  _progressText,
                  style: TextStyle(
                    color: colors.secondaryLabel,
                    fontSize: 15,
                    fontFeatures: tabularFigures,
                  ),
                ),
                const SizedBox(height: 14),
                _ProgressBar(
                  summary: summary,
                  launch: launch,
                  live: clockRunning,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _WeekStat(
                        swatch: colors.accent,
                        label: 'Week 1, from ${fmtShortDate(period.start)}',
                        hours: summary.week1,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _WeekStat(
                        swatch: colors.accentSoft,
                        label: 'Week 2, from ${fmtShortDate(period.midpoint)}',
                        hours: summary.week2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A small light beside the status line: green with a breathing glow while
/// on the clock, a dim grey dot while off it.
class _StatusLight extends StatelessWidget {
  static const double _size = 10;
  static const double _halo = 30;

  final bool on;

  const _StatusLight({required this.on});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: (_size - _halo) / 2,
            top: (_size - _halo) / 2,
            child: GlowPulse(color: colors.clockedIn, size: _halo, active: on),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: on ? colors.clockedIn : colors.tertiaryLabel,
              shape: BoxShape.circle,
            ),
            child: const SizedBox.square(dimension: _size),
          ),
        ],
      ),
    );
  }
}

/// Hours worked against the target. The fill slides to each new value, and
/// while a shift is running a soft light breathes at its leading edge.
class _ProgressBar extends StatelessWidget {
  static const double _height = 10;
  static const double _tipLight = 30;
  static const Duration _slide = Duration(milliseconds: 700);

  // The bar fills once at launch, after the card has arrived.
  static const Duration _fillStart = Duration(milliseconds: 260);
  static const Duration _fillLength = Duration(milliseconds: 620);

  final PeriodSummary summary;
  final Animation<double> launch;

  /// True while a shift is running in this period.
  final bool live;

  const _ProgressBar({
    required this.summary,
    required this.launch,
    required this.live,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final week1 = summary.week1Fraction.clamp(0.0, 1.0).toDouble();
    final total = (summary.week1Fraction + summary.week2Fraction)
        .clamp(0.0, 1.0)
        .toDouble();
    return Semantics(
      label: '${fmtHours(summary.total)} of ${summary.targetHours} target '
          'hours',
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            // Eases to each new value; only transforms change on the way.
            return TweenAnimationBuilder<Offset>(
              tween: Tween<Offset>(end: Offset(week1, total)),
              duration: reduceMotion ? Duration.zero : _slide,
              curve: AppMotion.easeOut,
              builder: (context, eased, _) => AnimatedBuilder(
                animation: launch,
                builder: (context, _) {
                  final grown =
                      Entrance.progress(launch, _fillStart, _fillLength);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(_height / 2),
                          child: ColoredBox(
                            color: colors.fill,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _fill(colors.accentSoft, eased.dy * grown),
                                _fill(colors.accent, eased.dx * grown),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -_tipLight / 2,
                        top: (_height - _tipLight) / 2,
                        child: Transform.translate(
                          offset: Offset(eased.dy * grown * width, 0),
                          child: GlowPulse(
                            color: colors.accent,
                            size: _tipLight,
                            active: live,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  /// A full-width fill squeezed from the left to [fraction] of the bar.
  Widget _fill(Color color, double fraction) {
    return Transform.scale(
      scaleX: fraction,
      alignment: Alignment.centerLeft,
      child: ColoredBox(color: color),
    );
  }
}

class _WeekStat extends StatelessWidget {
  final Color swatch;
  final String label;
  final double hours;

  const _WeekStat({
    required this.swatch,
    required this.label,
    required this.hours,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 8,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: swatch,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors.secondaryLabel, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          fmtHours(hours),
          style: TextStyle(
            color: colors.label,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            fontFeatures: tabularFigures,
          ),
        ),
      ],
    );
  }
}

class _PunchButton extends StatelessWidget {
  static const double _haloStrength = 0.45;

  final bool clockedIn;
  final VoidCallback onPressed;

  const _PunchButton({required this.clockedIn, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final duration =
        MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.standard;
    final fill = clockedIn ? AppColors.punchOut : AppColors.punchIn;
    return Pressable(
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        height: punchButtonHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(punchButtonHeight / 2),
          // A halo in the button's own colour, so it glows instead of
          // casting a grey shadow.
          boxShadow: [
            BoxShadow(
              color: fill.withValues(alpha: _haloStrength),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: AppMotion.easeOut,
          child: Text(
            clockedIn ? 'Punch out' : 'Punch in',
            key: ValueKey<bool>(clockedIn),
            style: const TextStyle(
              color: AppColors.onPunch,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
