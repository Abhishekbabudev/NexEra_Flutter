import 'package:material_ui/material_ui.dart';

import '../../charts/mp_donut_chart.dart';
import '../../charts/mp_line_chart.dart';
import '../../core/analytics_stats.dart';
import '../../core/nx_date.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_typography.dart';
import '../../models/task.dart';
import '../../services/app_services.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/nx_card.dart';
import '../../widgets/nx_dialogs.dart';
import '../../widgets/nx_icon.dart';
import '../navigation.dart';
import 'analytics_styles.dart';

/// Everything the screen shows, computed once per refresh.
class _AnalyticsData {
  const _AnalyticsData({
    this.completionPct = 0,
    this.totalTasks = 0,
    this.totalCompleted = 0,
    this.bestStreak = 0,
    this.miniCompletion = const <double>[0],
    this.miniStreak = const <double>[0],
    this.miniTasks = const <double>[0],
    this.miniCompleted = const <double>[0],
    this.trend = const <double>[],
    this.trendLabels = const <String>[],
    this.pieCompleted = 0,
    this.pieMissed = 0,
    this.pieTotal = 0,
  });

  final int completionPct, totalTasks, totalCompleted, bestStreak;
  final List<double> miniCompletion, miniStreak, miniTasks, miniCompleted;
  final List<double> trend;
  final List<String> trendLabels;
  final int pieCompleted, pieMissed, pieTotal;
}

/// Replays [builder] from 0 to 1 whenever [generation] changes (the MPAndroidChart
/// `animateX` / `animateY` that ran on every refresh).
class _Replay extends StatelessWidget {
  const _Replay({
    required this.generation,
    required this.duration,
    required this.builder,
  });

  final int generation;
  final Duration duration;
  final Widget Function(double t) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(generation),
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      builder: (BuildContext c, double t, Widget? child) => builder(t),
    );
  }
}

/// "Stats" screen (`AnalyticsActivity` + `activity_analytics.xml`).
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with WidgetsBindingObserver {
  bool _showingAll = true;
  int _selectedIndex = 0;
  int _generation = 0;
  List<Task> _tasks = <Task>[];
  _AnalyticsData _data = const _AnalyticsData();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _compute();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    if (!mounted) return;
    setState(_compute);
  }

  DateTime get _appFirstOpenedDay => NxDate.startOfDay(
    DateTime.fromMillisecondsSinceEpoch(AppServices.repo.getAppFirstOpened()),
  );

  /// `refreshCharts()`
  void _compute() {
    _tasks = AppServices.repo.getAll();
    _generation++;
    if (_showingAll) {
      _data = _computeAll(_tasks);
    } else if (_tasks.isNotEmpty && _selectedIndex < _tasks.length) {
      _data = _computeSingle(_tasks[_selectedIndex]);
    }
    // otherwise keep showing the previous data, as the Android code did
  }

  _AnalyticsData _computeAll(List<Task> tasks) {
    final AnalyticsStats st = AnalyticsStats(tasks, _appFirstOpenedDay);
    final DateTime start = _appFirstOpenedDay;
    final int days = AnalyticsStats.daysBetween(start, NxDate.today());
    final ({int completed, int missed, int total}) pie = st.pieAll();
    final int streak = st.bestStreakAll();
    return _AnalyticsData(
      completionPct: st.completionRateToday(),
      totalTasks: tasks.length,
      totalCompleted: st.totalCompletedAll(),
      bestStreak: streak,
      miniCompletion: st.ratesAll(start),
      miniCompleted: st.countsAll(start),
      miniTasks: st.activeTaskCounts(start),
      miniStreak: AnalyticsStats.flatLine(streak.toDouble(), days),
      trend: st.trendAll(),
      trendLabels: st.trendLabelsAll(),
      pieCompleted: pie.completed,
      pieMissed: pie.missed,
      pieTotal: pie.total,
    );
  }

  _AnalyticsData _computeSingle(Task task) {
    final DateTime start = task.startDay;
    final int days = AnalyticsStats.daysBetween(start, NxDate.today());
    final int streak = AnalyticsStats.bestStreakSingle(task);
    final ({int completed, int missed, int total}) pie =
        AnalyticsStats.pieSingle(task);
    return _AnalyticsData(
      completionPct: task.completionRate().toInt(),
      totalTasks: 1,
      totalCompleted: task.totalCompleted(),
      bestStreak: streak,
      miniCompletion: AnalyticsStats.ratesSingle(task, start),
      miniCompleted: AnalyticsStats.countsSingle(task, start),
      miniTasks: AnalyticsStats.flatLine(1, days),
      miniStreak: AnalyticsStats.flatLine(streak.toDouble(), days),
      trend: AnalyticsStats.ratesSingle(task, start),
      trendLabels: AnalyticsStats.trendLabelsSingle(task),
      pieCompleted: pie.completed,
      pieMissed: pie.missed,
      pieTotal: pie.total,
    );
  }

  // ── interaction ───────────────────────────────────────────────────────

  void _selectAll() {
    setState(() {
      _showingAll = true;
      _compute();
    });
  }

  void _selectSingle() {
    setState(() {
      _showingAll = false;
      _compute();
    });
    _promptTaskPicker();
  }

  Future<void> _promptTaskPicker() async {
    final List<Task> tasks = AppServices.repo.getAll();
    if (tasks.isEmpty) return;
    final int? which = await showNxItemPicker(
      context,
      title: 'Select Task',
      items: tasks.map((Task t) => t.name).toList(),
    );
    if (which == null || !mounted) return;
    setState(() {
      _selectedIndex = which;
      _compute();
    });
  }

  Future<void> _onTab(NavTab tab) async {
    await navigateFromTab(context, NavTab.stats, tab);
    _refresh();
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
                padding: AppStyles.scrollPadding(navInset, top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _tabs(),
                    if (!_showingAll) _taskSelector(),
                    _overviewCard(),
                    _trendCard(),
                    _taskOverviewCard(),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavBar(current: NavTab.stats, onTab: _onTab),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabs() {
    Widget tab(String label, bool selected, bool bold, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: AnalyticsStyles.tab(selected),
            child: Text(
              label,
              // The Android code never changed the text style on selection:
              // "All Tasks" is always bold, "Single Task" always regular.
              style: AnalyticsStyles.tabLabel(selected, bold: bold),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 44,
      margin: AppStyles.sectionMargin,
      padding: AnalyticsStyles.tabsPadding,
      decoration: AnalyticsStyles.tabs,
      child: Row(
        children: <Widget>[
          tab('All Tasks', _showingAll, true, _selectAll),
          tab('Single Task', !_showingAll, false, _selectSingle),
        ],
      ),
    );
  }

  Widget _taskSelector() {
    final String label = _tasks.isNotEmpty && _selectedIndex < _tasks.length
        ? _tasks[_selectedIndex].name
        : 'Select a task';
    return Padding(
      padding: AppStyles.compactMargin,
      child: NxCard(
        radius: AnalyticsStyles.selectorRadius,
        elevation: AppStyles.cardElevation,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _promptTaskPicker,
          child: SizedBox(
            height: 48,
            child: Padding(
              padding: AnalyticsStyles.selectorPadding,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AnalyticsStyles.selector,
                    ),
                  ),
                  const NxIcon(
                    NxIcons.dropdown,
                    size: AnalyticsStyles.selectorIconSize,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overviewCard() {
    Widget mini(List<double> values) => Padding(
      padding: AnalyticsStyles.miniPadding,
      child: SizedBox(height: 36, child: MpLineChart.mini(values: values)),
    );
    Widget stat(String label, Widget value, List<double> series) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: AppTypography.hint),
          value,
          mini(series),
        ],
      ),
    );
    Text big(String s) => Text(s, style: AppTypography.metric);

    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.compactMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: AnalyticsStyles.titlePadding,
            child: Text('Overview', style: AppTypography.sectionTitle),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              stat(
                'Completion',
                big('${_data.completionPct}%'),
                _data.miniCompletion,
              ),
              stat(
                'Best Streak',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    big('${_data.bestStreak}'),
                    Text(' days', style: AppTypography.metricLabel),
                  ],
                ),
                _data.miniStreak,
              ),
              stat('Total Tasks', big('${_data.totalTasks}'), _data.miniTasks),
              stat(
                'Total Completed',
                big('${_data.totalCompleted}'),
                _data.miniCompleted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trendCard() {
    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.compactMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: AnalyticsStyles.rowPadding,
            child: Text('Completion Trend', style: AppTypography.sectionTitle),
          ),
          SizedBox(
            height: 200,
            child: _Replay(
              generation: _generation,
              duration: const Duration(milliseconds: 600),
              builder: (double t) => MpLineChart.trend(
                values: _data.trend,
                labels: _data.trendLabels,
                phase: t,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskOverviewCard() {
    final int total = _data.pieTotal;
    final int completed = _data.pieCompleted;
    final int missed = _data.pieMissed;
    final int pct = total == 0 ? 0 : completed * 100 ~/ total;
    final int missedPct = total == 0 ? 0 : missed * 100 ~/ total;

    // Keep fixed slots so a missed-only chart retains the missed color.
    final List<double> values = <double>[
      completed.toDouble(),
      missed.toDouble(),
    ];

    Widget legend(Color color, String label, String value) => Padding(
      padding: AnalyticsStyles.rowPadding,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: AnalyticsStyles.legendMarkerSize,
            height: AnalyticsStyles.legendMarkerSize,
            child: ColoredBox(color: color),
          ),
          Expanded(
            child: Padding(
              padding: AnalyticsStyles.legendTextPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(label, style: AppTypography.metricLabel),
                  Text(value, style: AppTypography.value),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.sectionMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: AnalyticsStyles.titlePadding,
            child: Text('Task Overview', style: AppTypography.sectionTitle),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: AnalyticsStyles.donutSize,
                height: AnalyticsStyles.donutSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    _Replay(
                      generation: _generation,
                      duration: const Duration(milliseconds: 800),
                      builder: (double t) => MpDonutChart(
                        values: values,
                        colors: AnalyticsStyles.donutColors,
                        phase: t,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text('$pct%', style: AnalyticsStyles.donutPercentage),
                        Text('Completed', style: AppTypography.caption),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: AnalyticsStyles.legendPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      legend(
                        AppColors.chartCompleted,
                        'Completed',
                        '$completed ($pct%)',
                      ),
                      legend(
                        AppColors.chartMissed,
                        'Missed',
                        '$missed ($missedPct%)',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
