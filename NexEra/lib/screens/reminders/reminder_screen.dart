import 'package:material_ui/material_ui.dart';

import '../../core/nx_date.dart';
import '../../core/theme/app_buttons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_inputs.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_typography.dart';
import '../../data/task_repository.dart';
import '../../models/reminder.dart';
import '../../services/app_services.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/nx_card.dart';
import '../../widgets/nx_dialogs.dart';
import '../../widgets/nx_error_bubble.dart';
import '../../widgets/nx_icon.dart';
import '../../widgets/nx_icon_button.dart';
import '../../widgets/nx_toast.dart';
import '../navigation.dart';
import 'reminder_styles.dart';

/// "Reminders" screen (`ReminderActivity` + `activity_reminder.xml`).
class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen>
    with WidgetsBindingObserver {
  final TextEditingController _textCtrl = TextEditingController();
  final TaskRepository _repo = AppServices.repo;

  ReminderType _type = ReminderType.everyday;
  int _hour = -1;
  int _minute = -1;
  int _dateMillis = -1;
  bool _textError = false;
  List<Reminder> _reminders = <Reminder>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reminders = _repo.getAllReminders();
    _refreshList();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshList();
  }

  /// Also drops one-time reminders that fired more than 30 minutes ago.
  Future<void> _refreshList() async {
    final List<Reminder> expired = _repo.purgeExpiredReminders();
    for (final Reminder r in expired) {
      await AppServices.notifications.cancel(r);
    }
    if (!mounted) return;
    setState(() => _reminders = _repo.getAllReminders());
  }

  void _clearForm() {
    _textCtrl.clear();
    _hour = -1;
    _minute = -1;
    _dateMillis = -1;
    _type = ReminderType.everyday;
  }

  // ── pickers ───────────────────────────────────────────────────────────

  Future<void> _pickTime() async {
    final DateTime now = NxDate.now();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _hour >= 0 ? _hour : now.hour,
        minute: _minute >= 0 ? _minute : now.minute,
      ),
      builder: (BuildContext ctx, Widget? child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    setState(() {
      _hour = picked.hour;
      _minute = picked.minute;
    });
  }

  Future<void> _pickDate() async {
    final DateTime initial = _dateMillis > 0
        ? DateTime.fromMillisecondsSinceEpoch(_dateMillis)
        : NxDate.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _dateMillis = DateTime(
        picked.year,
        picked.month,
        picked.day,
      ).millisecondsSinceEpoch;
    });
  }

  // ── actions ───────────────────────────────────────────────────────────

  Future<void> _save() async {
    final String text = _textCtrl.text.trim();
    if (text.isEmpty) {
      setState(() => _textError = true);
      return;
    }
    if (_hour < 0 || _minute < 0) {
      NxToast.show(context, 'Please pick a time');
      return;
    }
    if (_type == ReminderType.oneTime && _dateMillis < 0) {
      NxToast.show(context, 'Please pick a date');
      return;
    }
    if (_type == ReminderType.oneTime) {
      final DateTime pickedDate = DateTime.fromMillisecondsSinceEpoch(
        _dateMillis,
      );
      final DateTime trigger = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        _hour,
        _minute,
      );
      if (!trigger.isAfter(NxDate.now())) {
        NxToast.show(context, 'Choose a future date and time');
        return;
      }
    }
    final bool permissionGranted = await AppServices.notifications
        .requestPermission();
    if (!permissionGranted) {
      if (mounted) {
        final bool openSettings = await showNxConfirmDialog(
          context,
          title: 'Allow Notifications',
          message: 'Notifications are currently disabled. Open Settings to allow reminders?',
          positive: 'Open Settings',
          negative: 'Cancel',
        );
        if (openSettings) {
          await AppServices.notifications.openNotificationSettings();
        }
      }
      return;
    }
    await AppServices.notifications.rescheduleAll(_repo.getAllReminders());
    final Reminder reminder = Reminder(
      id: TaskRepository.newId(),
      text: text,
      type: _type,
      hour: _hour,
      minute: _minute,
      dateMillis: _type == ReminderType.oneTime ? _dateMillis : 0,
    );
    final bool scheduled = await AppServices.notifications.schedule(reminder);
    if (!scheduled) {
      if (mounted) {
        NxToast.show(
          context,
          'Could not schedule reminder. Check notification settings.',
        );
      }
      return;
    }
    _repo.addReminder(reminder);
    if (!mounted) return;
    NxToast.show(context, 'Reminder set! ✅');
    FocusScope.of(context).unfocus();
    setState(() {
      _clearForm();
      _textError = false;
    });
    await _refreshList();
  }

  Future<void> _confirmDelete(Reminder reminder) async {
    final bool ok = await showNxConfirmDialog(
      context,
      title: 'Delete Reminder',
      message: 'Remove "${reminder.text}"?',
      positive: 'Delete',
      negative: 'Cancel',
    );
    if (!ok || !mounted) return;
    await AppServices.notifications.cancel(reminder);
    _repo.deleteReminder(reminder.id);
    await _refreshList();
  }

  Future<void> _onTab(NavTab tab) async {
    await navigateFromTab(context, NavTab.reminders, tab);
    if (mounted) await _refreshList();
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
                padding: AppStyles.scrollPadding(navInset, top: 8),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: 56,
                      child: Center(
                        child: Text('Reminders', style: ReminderStyles.title),
                      ),
                    ),
                    _addCard(),
                    Padding(
                      padding: AppStyles.headingPadding,
                      child: Text(
                        'Scheduled Reminders',
                        style: AppTypography.sectionTitle,
                      ),
                    ),
                    if (_reminders.isEmpty) _emptyState(),
                    for (final Reminder r in _reminders) _reminderRow(r),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavBar(current: NavTab.reminders, onTab: _onTab),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addCard() {
    return NxCard(
      radius: AppStyles.sectionRadius,
      elevation: AppStyles.sectionElevation,
      margin: AppStyles.sectionMargin,
      padding: AppStyles.sectionPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Add Reminder', style: AppTypography.sectionTitle),
          const SizedBox(height: 12),
          // text input
          NxInputBox(
            height: ReminderStyles.fieldHeight,
            padding: ReminderStyles.fieldPadding,
            child: Row(
              children: <Widget>[
                _emojiBox('🔔'),
                Expanded(
                  child: Padding(
                    padding: ReminderStyles.labelPadding,
                    child: TextField(
                      controller: _textCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                      cursorColor: AppInputs.cursor,
                      style: AppInputs.text,
                      onChanged: (_) {
                        if (_textError) setState(() => _textError = false);
                      },
                      decoration: AppInputs.collapsed(
                        'e.g. Class at 10:30, Meeting, Gym…',
                      ),
                    ),
                  ),
                ),
                if (_textError) const NxErrorBadge(),
              ],
            ),
          ),
          if (_textError)
            const Padding(
              padding: AppInputs.errorMargin,
              child: NxErrorBubble(message: 'Please enter a reminder text'),
            ),
          const SizedBox(height: 12),
          // type toggle
          Row(
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: ReminderStyles.dailyPadding,
                  child: _typeButton('Every Day', ReminderType.everyday),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: ReminderStyles.oncePadding,
                  child: _typeButton('One-time', ReminderType.oneTime),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_type == ReminderType.oneTime) ...<Widget>[
            _pickerRow(
              emoji: '📅',
              label: _dateMillis > 0
                  ? NxDate.monthDayYear(
                      DateTime.fromMillisecondsSinceEpoch(_dateMillis),
                    )
                  : 'Pick a date',
              hasValue: _dateMillis > 0,
              onTap: _pickDate,
            ),
            const SizedBox(height: 12),
          ],
          _pickerRow(
            emoji: '⏰',
            label: _hour >= 0 && _minute >= 0
                ? NxDate.hhmm(_hour, _minute)
                : 'Pick a time',
            hasValue: _hour >= 0 && _minute >= 0,
            onTap: _pickTime,
          ),
          const SizedBox(height: 16),
          _addButton(),
        ],
      ),
    );
  }

  Widget _emojiBox(String emoji) => SizedBox(
    width: ReminderStyles.fieldIconSize,
    height: ReminderStyles.fieldIconSize,
    child: Center(child: Text(emoji, style: AppTypography.emoji)),
  );

  Widget _typeButton(String label, ReminderType type) {
    final bool selected = _type == type;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _type = type),
      child: Container(
        height: ReminderStyles.typeHeight,
        alignment: Alignment.center,
        decoration: ReminderStyles.typeButton(selected),
        child: Text(label, style: ReminderStyles.typeLabel(selected)),
      ),
    );
  }

  Widget _pickerRow({
    required String emoji,
    required String label,
    required bool hasValue,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: NxInputBox(
        height: ReminderStyles.fieldHeight,
        padding: ReminderStyles.fieldPadding,
        child: Row(
          children: <Widget>[
            _emojiBox(emoji),
            Expanded(
              child: Padding(
                padding: ReminderStyles.labelPadding,
                child: Text(
                  label,
                  style: hasValue ? AppInputs.text : AppInputs.hint,
                ),
              ),
            ),
            const NxIcon(
              NxIcons.chevronRight,
              size: ReminderStyles.chevronSize,
            ),
          ],
        ),
      ),
    );
  }

  /// `<Button>` in a MaterialComponents theme: upper-case label, 0.0893em
  /// letter spacing, custom green rounded background, no ripple.
  Widget _addButton() {
    return GestureDetector(
      onTap: _save,
      child: Material(
        color: AppButtons.primaryColor,
        elevation: AppButtons.primaryElevation,
        shadowColor: AppStyles.shadow,
        surfaceTintColor: AppStyles.surfaceTint,
        borderRadius: AppButtons.primaryRadius,
        child: SizedBox(
          height: AppButtons.primaryHeight,
          child: Center(
            child: Text('ADD REMINDER', style: AppButtons.primaryLabel),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: ReminderStyles.emptyPadding,
      child: Column(
        children: <Widget>[
          Text('🔕', style: ReminderStyles.emptyIcon),
          const SizedBox(height: 12),
          Text('No reminders yet', style: ReminderStyles.emptyTitle),
          const SizedBox(height: 6),
          Text(
            'Add a reminder above to get started',
            style: ReminderStyles.emptyHint,
          ),
        ],
      ),
    );
  }

  Widget _reminderRow(Reminder r) {
    return NxCard(
      radius: AppStyles.cardRadius,
      elevation: ReminderStyles.itemElevation,
      margin: ReminderStyles.itemMargin,
      padding: ReminderStyles.itemPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Container(
            width: ReminderStyles.bellSize,
            height: ReminderStyles.bellSize,
            alignment: Alignment.center,
            decoration: AppButtons.selected,
            child: Text('🔔', style: ReminderStyles.bell),
          ),
          Expanded(
            child: Padding(
              padding: ReminderStyles.detailsPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    r.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ReminderStyles.message,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      _chip(
                        NxDate.hhmm(r.hour, r.minute),
                        ReminderStyles.time,
                        selected: true,
                      ),
                      const SizedBox(width: 6),
                      _chip(
                        r.isEveryday ? 'Every Day' : 'One-time',
                        AppTypography.caption,
                        selected: false,
                      ),
                      if (r.isOneTime) ...<Widget>[
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            NxDate.monthDayYear(
                              DateTime.fromMillisecondsSinceEpoch(r.dateMillis),
                            ),
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.hint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          NxIconButton(
            icon: NxIcons.delete,
            boxSize: ReminderStyles.deleteSize,
            onTap: () => _confirmDelete(r),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, TextStyle style, {required bool selected}) {
    return Container(
      padding: ReminderStyles.chipPadding,
      decoration: AppButtons.choice(selected),
      child: Text(text, style: style),
    );
  }
}
