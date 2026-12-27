import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/motivation.dart';
import '../../core/nx_date.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_typography.dart';
import '../../models/task.dart';
import '../../services/app_services.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/circular_progress.dart';
import '../../widgets/nx_card.dart';
import '../../widgets/nx_icon.dart';
import '../../widgets/nx_icon_button.dart';
import '../navigation.dart';
import 'main_styles.dart';

/// "Today" screen (`MainActivity` + `activity_main.xml`).
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  late DateTime _rangeStart;
  late List<DateTime> _rangeDays;
  late String _lastTodayKey;
  List<Task> _tasks = <Task>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rangeStart = NxDate.weekStart(NxDate.today());
    _rangeDays = NxDate.sevenDaysFrom(_rangeStart);
    _lastTodayKey = NxDate.todayKey();
    _load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        Future<void>.delayed(
          const Duration(milliseconds: 250),
          AppServices.notifications.requestPermissionOnLaunch,
        ),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// `onResume`
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _load() {
    _syncRangeWhenDateChanges();
    _tasks = AppServices.repo.getAll();
  }

  void _refresh() {
    if (!mounted) return;
    setState(_load);
  }

  // ── range handling (verbatim logic of MainActivity) ───────────────────

  DateTime get _appFirstOpenedDay => NxDate.startOfDay(
    DateTime.fromMillisecondsSinceEpoch(AppServices.repo.getAppFirstOpened()),
  );

  void _clampRangeToStartDate() {
    final DateTime appStartWeek = NxDate.weekStart(_appFirstOpenedDay);
    if (_rangeStart.isBefore(appStartWeek)) _rangeStart = appStartWeek;
  }

  bool get _canGoBack =>
      _rangeStart.isAfter(NxDate.weekStart(_appFirstOpenedDay));

  void _syncRangeWhenDateChanges() {
    final String todayKey = NxDate.todayKey();
    if (todayKey != _lastTodayKey) {
      _rangeStart = NxDate.weekStart(NxDate.today());
      _rangeDays = NxDate.sevenDaysFrom(_rangeStart);
      _lastTodayKey = todayKey;
    }
  }

  void _shiftWeek(int days) {
    _rangeStart = NxDate.addDays(_rangeStart, days);
    _clampRangeToStartDate();
    _rangeDays = NxDate.sevenDaysFrom(_rangeStart);
    _refresh();
  }

  void _prevMonth() {
    _rangeStart = NxDate.addMonths(_rangeStart, -1);
    _clampRangeToStartDate();
    _rangeDays = NxDate.sevenDaysFrom(_rangeStart);
    _refresh();
  }

  void _onTick(Task task, String dateKey) {
    // Only allow tick on today
    if (dateKey != NxDate.todayKey()) return;
    AppServices.repo.toggleCompletion(task.id, dateKey);
    _refresh();
  }

  Future<void> _onTab(NavTab tab) async {
    await navigateFromTab(context, NavTab.today, tab);
    _refresh(); // onResume
  }

  // ── build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final double navInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: SingleChildScrollView(
                padding: AppStyles.scrollPadding(navInset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // paddingTop 16 + empty title row (paddingBottom 12)
                    const SizedBox(height: 28),
                    _progressCard(),
                    _calendarCard(),
                    _tasksCard(),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavBar(current: NavTab.today, onTab: _onTab),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressCard() {
    final String today = NxDate.todayKey();
    final List<Task> activeTasks = _tasks
        .where((Task t) => !t.startDay.isAfter(NxDate.today()))
        .toList();
    final int total = activeTasks.length;
    final int done = activeTasks
        .where((Task t) => t.isCompletedOn(today))
        .length;
    final String frac = '$done/$total';
    final int pct = total == 0 ? 0 : done * 100 ~/ total;

    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.sectionMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text("Today's Progress", style: MainStyles.progressTitle),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: MainStyles.progressSize,
                height: MainStyles.progressSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    NxCircularProgress(progress: pct.toDouble()),
                    Text(frac, style: AppTypography.value),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: MainStyles.countPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(frac, style: AppTypography.metric),
                      Text('Completed', style: AppTypography.metricLabel),
                    ],
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Padding(
                    padding: MainStyles.trailingPadding,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        Text('$pct%', style: MainStyles.percentage),
                        SizedBox(
                          width: 96,
                          child: Text(
                            motivationFor(pct),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: MainStyles.motivation,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text('🌿', style: MainStyles.leaf),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calendarCard() {
    final bool canGoBack = _canGoBack;
    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.compactMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        children: <Widget>[
          // Month header
          SizedBox(
            height: 32,
            child: Stack(
              children: <Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: NxIconButton(
                    icon: NxIcons.arrowBack,
                    boxSize: MainStyles.monthButtonSize,
                    enabled: canGoBack,
                    onTap: _prevMonth,
                  ),
                ),
                Center(
                  child: Text(
                    NxDate.monthYear(_rangeStart),
                    style: MainStyles.month,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      NxIconButton(
                        icon: NxIcons.arrowBack,
                        boxSize: MainStyles.weekButtonSize,
                        enabled: canGoBack,
                        onTap: () => _shiftWeek(-7),
                      ),
                      const SizedBox(width: 4),
                      NxIconButton(
                        icon: NxIcons.chevronRight,
                        boxSize: MainStyles.weekButtonSize,
                        onTap: () => _shiftWeek(7),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Day names
          Row(
            children: <Widget>[
              for (final DateTime day in _rangeDays)
                Expanded(
                  child: SizedBox(
                    height: 20,
                    child: Center(
                      child: Text(
                        NxDate.dayName(day),
                        style: MainStyles.weekday,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          // Dates (today = oval, as in bg_date_selected.xml)
          Row(
            children: <Widget>[
              for (final DateTime day in _rangeDays)
                Expanded(child: _dateCell(day)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateCell(DateTime day) {
    final bool isToday = NxDate.isToday(day);
    final Text label = Text('${day.day}', style: MainStyles.date(isToday));
    return SizedBox(
      height: 34,
      child: isToday
          ? ClipOval(
              child: ColoredBox(
                color: AppColors.greenPrimary,
                child: Center(child: label),
              ),
            )
          : Center(child: label),
    );
  }

  Widget _tasksCard() {
    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.sectionMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // header row: "Task" + tick header letters
          SizedBox(
            height: 32,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 5,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Task', style: MainStyles.taskHeader),
                  ),
                ),
                Expanded(
                  flex: 7,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final DateTime day in _rangeDays)
                        Expanded(
                          child: Text(
                            NxDate.dayName(day).substring(0, 1),
                            textAlign: TextAlign.center,
                            style: MainStyles.dayInitial(NxDate.isToday(day)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const SizedBox(
            height: 1,
            child: ColoredBox(color: AppColors.divider),
          ),
          const SizedBox(height: 8),
          for (final Task task in _tasks) _taskRow(task),
          Padding(
            padding: MainStyles.hintPadding,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text('💡 ', style: MainStyles.hintIcon),
                Text('Tap on a cell to mark complete', style: MainStyles.hint),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskRow(Task task) {
    final EdgeInsets cellPadding = MainStyles.cellPadding(
      MediaQuery.devicePixelRatioOf(context),
    );
    return SizedBox(
      height: 48,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Padding(
              padding: MainStyles.trailingPadding,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: Center(
                      child: Text(
                        task.icon ?? '📋',
                        style: AppTypography.emoji,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: MainStyles.namePadding,
                      child: Text(
                        task.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: MainStyles.taskName,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 7,
            child: Row(
              children: <Widget>[
                for (final DateTime day in _rangeDays)
                  Expanded(
                    child: Padding(
                      padding: cellPadding,
                      child: _tickCell(task, day),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tickCell(Task task, DateTime day) {
    final String dateKey = NxDate.toKey(day);
    final bool isToday = NxDate.isToday(day);
    final bool isFuture = NxDate.isFuture(day);
    final bool checked = task.isCompletedOn(dateKey);
    final bool beforeStart = NxDate.startOfDay(day).isBefore(task.startDay);

    // Cells are `Ink` so the tap ripple is drawn *above* the box, like the
    // Android foreground ripple. View alpha is applied to the colours.
    Widget box;
    if (beforeStart || isFuture) {
      box = _uncheckedBox(MainStyles.disabled);
    } else if (checked) {
      box = Ink(
        width: MainStyles.tickSize,
        height: MainStyles.tickSize,
        decoration: MainStyles.checked,
        child: const Center(child: NxIcon(NxIcons.check)),
      );
    } else {
      box = _uncheckedBox(isToday ? MainStyles.today : MainStyles.past);
    }

    final bool enabled = !isFuture && !beforeStart;
    return SizedBox(
      height: 36,
      child: Center(
        child: enabled
            ? InkResponse(
                onTap: () => _onTick(task, dateKey),
                radius: MainStyles.tickRipple,
                child: box,
              )
            : box,
      ),
    );
  }

  Widget _uncheckedBox(BoxDecoration decoration) => Ink(
    width: MainStyles.tickSize,
    height: MainStyles.tickSize,
    decoration: decoration,
  );
}
