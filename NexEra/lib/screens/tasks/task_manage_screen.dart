import 'package:material_ui/material_ui.dart';

import '../../core/nx_date.dart';
import '../../core/theme/app_buttons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_inputs.dart';
import '../../core/theme/app_styles.dart';
import '../../core/theme/app_typography.dart';
import '../../data/task_repository.dart';
import '../../models/task.dart';
import '../../services/app_services.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/nx_card.dart';
import '../../widgets/nx_dialogs.dart';
import '../../widgets/nx_error_bubble.dart';
import '../../widgets/nx_icon.dart';
import '../../widgets/nx_icon_button.dart';
import '../../widgets/nx_toast.dart';
import '../navigation.dart';
import 'task_manage_styles.dart';

const List<String> _emojiIcons = <String>[
  '☀️', '🏃', '💧', '📚', '💻', '✏️', '🌙', '☁️', //
  '🌿', '🏋️', '🧠', '❤️', '⭐', '🚩', '🎯', '📋',
];

const String _defaultIcon = '☀️';

/// "Add New Task" screen (`TaskManageActivity` + `activity_task_manage.xml`).
class TaskManageScreen extends StatefulWidget {
  const TaskManageScreen({super.key});

  @override
  State<TaskManageScreen> createState() => _TaskManageScreenState();
}

class _TaskManageScreenState extends State<TaskManageScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TaskRepository _repo = AppServices.repo;

  String _selectedIcon = _defaultIcon;
  String? _editingTaskId;
  String _title = 'Add New Task';
  bool _nameError = false;
  List<Task> _tasks = <Task>[];

  @override
  void initState() {
    super.initState();
    _tasks = _repo.getAll();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _refreshList() => setState(() => _tasks = _repo.getAll());

  void _loadForEdit(Task task) {
    setState(() {
      _editingTaskId = task.id;
      _nameCtrl.text = task.name;
      _selectedIcon = task.icon ?? _defaultIcon;
      _title = 'Edit';
      _nameError = false;
    });
  }

  void _clearForm() {
    _nameCtrl.clear();
    _selectedIcon = _defaultIcon;
    _title = 'Add New Task';
    _editingTaskId = null;
  }

  void _save() {
    final String name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    if (_editingTaskId == null) {
      _repo.add(
        Task(
          id: TaskRepository.newId(),
          name: name,
          category: '',
          icon: _selectedIcon,
          note: '',
          startDate: NxDate.today().millisecondsSinceEpoch,
        ),
      );
      NxToast.show(context, 'Task added!');
    } else {
      final Task? t = _repo.getById(_editingTaskId!);
      if (t != null) {
        t.name = name;
        t.category = '';
        t.icon = _selectedIcon;
        t.note = '';
        t.reminder = null;
        _repo.update(t);
        NxToast.show(context, 'Task updated!');
      }
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _clearForm();
      _nameError = false;
      _tasks = _repo.getAll();
    });
  }

  Future<void> _confirmDelete(Task task) async {
    final bool ok = await showNxConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Delete "${task.name}"? All completion data will be lost.',
      positive: 'Delete',
      negative: 'Cancel',
    );
    if (!ok || !mounted) return;
    _repo.delete(task.id);
    setState(() {
      if (task.id == _editingTaskId) {
        _clearForm();
      }
      _tasks = _repo.getAll();
    });
  }

  Future<void> _onTab(NavTab tab) async {
    await navigateFromTab(context, NavTab.addTask, tab);
    if (mounted) _refreshList();
  }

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
                padding: AppStyles.scrollPadding(navInset, gap: 28),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _topBar(),
                    _nameField(),
                    _sectionLabel('Icon'),
                    _iconGrid(),
                    _sectionLabel('Existing Tasks'),
                    Padding(
                      padding: TaskManageStyles.horizontalPadding,
                      child: Column(
                        children: <Widget>[
                          for (final Task t in _tasks) _taskItem(t),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: BottomNavBar(current: NavTab.addTask, onTab: _onTab),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: TaskManageStyles.toolbarPadding,
        child: Stack(
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: NxIconButton(
                icon: NxIcons.arrowBack,
                boxSize: TaskManageStyles.backButtonSize,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
            Center(child: Text(_title, style: TaskManageStyles.title)),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: TaskManageStyles.saveMargin,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _save,
                  child: Padding(
                    padding: AppButtons.padding,
                    child: Text('Save', style: AppButtons.save),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameField() {
    return Padding(
      padding: AppStyles.compactMargin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          NxInputBox(
            height: TaskManageStyles.inputHeight,
            padding: TaskManageStyles.horizontalPadding,
            child: Row(
              children: <Widget>[
                const Opacity(
                  opacity: TaskManageStyles.inputIconOpacity,
                  child: NxIcon(
                    NxIcons.today,
                    size: TaskManageStyles.inputIconSize,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: TaskManageStyles.namePadding,
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      cursorColor: AppInputs.cursor,
                      style: AppInputs.text,
                      onChanged: (_) {
                        if (_nameError) setState(() => _nameError = false);
                      },
                      decoration: AppInputs.collapsed('Task name'),
                    ),
                  ),
                ),
                if (_nameError) const NxErrorBadge(),
              ],
            ),
          ),
          if (_nameError)
            const Padding(
              padding: AppInputs.errorMargin,
              child: NxErrorBubble(message: 'Task name required'),
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: AppStyles.headingPadding,
    child: Text(text, style: AppTypography.sectionTitle),
  );

  Widget _iconGrid() {
    return NxCard(
      radius: AppStyles.cardRadius,
      elevation: AppStyles.cardElevation,
      margin: AppStyles.sectionMargin,
      padding: TaskManageStyles.gridPadding,
      child: Align(
        alignment: Alignment.topLeft,
        child: Wrap(
          children: <Widget>[
            for (final String icon in _emojiIcons)
              Padding(
                padding: TaskManageStyles.iconPadding,
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIcon = icon),
                  child: Container(
                    width: TaskManageStyles.iconSize,
                    height: TaskManageStyles.iconSize,
                    alignment: Alignment.center,
                    decoration: AppButtons.choice(icon == _selectedIcon),
                    child: Text(icon, style: TaskManageStyles.gridIcon),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _taskItem(Task task) {
    return NxCard(
      radius: TaskManageStyles.itemRadius,
      elevation: AppStyles.cardElevation,
      margin: TaskManageStyles.itemMargin,
      child: SizedBox(
        height: 60,
        child: Padding(
          padding: TaskManageStyles.horizontalPadding,
          child: Row(
            children: <Widget>[
              SizedBox(
                width: TaskManageStyles.itemIconSize,
                height: TaskManageStyles.itemIconSize,
                child: Center(
                  child: Text(
                    task.icon ?? '📋',
                    style: TaskManageStyles.itemIcon,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: TaskManageStyles.itemPadding,
                  child: Text(
                    task.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TaskManageStyles.itemName,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _loadForEdit(task),
                child: Padding(
                  padding: AppButtons.padding,
                  child: Text('✏️', style: TaskManageStyles.itemIcon),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _confirmDelete(task),
                child: Padding(
                  padding: AppButtons.padding,
                  child: Text('🗑️', style: TaskManageStyles.itemIcon),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
