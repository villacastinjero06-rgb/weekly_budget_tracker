import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math' as math;

const appGreen = Color(0xFF21866B);
final money =
    NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: 2);
final notifications = FlutterLocalNotificationsPlugin();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BudgetApp());
}

class BudgetApp extends StatelessWidget {
  const BudgetApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Weekly Budget Tracker',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: appGreen),
            scaffoldBackgroundColor: const Color(0xFFF5F7F6),
            useMaterial3: true),
        home: const BudgetHome(),
      );
}

class TransactionEntry {
  final String id;
  final String kind; // income or expense
  final double amount;
  final String category;
  final String note;
  final DateTime date;
  TransactionEntry(
      {required this.id,
      required this.kind,
      required this.amount,
      required this.category,
      required this.note,
      required this.date});
  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'amount': amount,
        'category': category,
        'note': note,
        'date': date.toIso8601String()
      };
  factory TransactionEntry.fromJson(Map<String, dynamic> j) => TransactionEntry(
      id: j['id'],
      kind: j['kind'],
      amount: (j['amount'] as num).toDouble(),
      category: j['category'] ?? 'Other',
      note: j['note'] ?? '',
      date: DateTime.parse(j['date']));
}

class WeekRecord {
  final DateTime start;
  final DateTime end;
  final double budget;

  const WeekRecord({required this.start, required this.end, required this.budget});

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'budget': budget,
      };

  factory WeekRecord.fromJson(Map<String, dynamic> json) => WeekRecord(
        start: DateTime.parse(json['start']),
        end: DateTime.parse(json['end']),
        budget: (json['budget'] as num).toDouble(),
      );
}

class SpendingAlert {
  final String id;
  final double percentage;
  final bool enabled;

  const SpendingAlert({
    required this.id,
    required this.percentage,
    this.enabled = true,
  });

  SpendingAlert copyWith({double? percentage, bool? enabled}) => SpendingAlert(
        id: id,
        percentage: percentage ?? this.percentage,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'percentage': percentage,
        'enabled': enabled,
      };

  factory SpendingAlert.fromJson(Map<String, dynamic> json) => SpendingAlert(
        id: json['id'].toString(),
        percentage: (json['percentage'] as num).toDouble(),
        enabled: json['enabled'] as bool? ?? true,
      );
}

class BudgetHome extends StatefulWidget {
  const BudgetHome({super.key});
  @override
  State<BudgetHome> createState() => _BudgetHomeState();
}

class _BudgetHomeState extends State<BudgetHome>
    with SingleTickerProviderStateMixin {
  Widget _buildSplashScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _splashController,
                    builder: (context, child) {
                      final angle = _splashController.value * math.pi * 2;

                      return Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0015)
                          ..rotateY(angle),
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFE082),
                                Color(0xFFB8860B),
                                Color(0xFFFFD54F),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFD54F),
                              width: 5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.yellow.withOpacity(0.25),
                                blurRadius: 25,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '\$',
                              style: const TextStyle(
                                fontSize: 72,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFFEB3B),
                                shadows: [
                                  Shadow(
                                    color: Colors.black45,
                                    blurRadius: 5,
                                    offset: Offset(2, 3),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 35),
                  const Text(
                    'WEEKLY BUDGET TRACKER',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'MANAGE YOUR MONEY. STAY ON TRACK.',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 10,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 32,
              right: 32,
              bottom: 30,
              child: Column(
                children: [
                  const Text(
                    'LOADING YOUR BUDGET...',
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 11,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: const LinearProgressIndicator(
                      minHeight: 5,
                      backgroundColor: Colors.white12,
                      color: Color(0xFFFFD54F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double weeklyBudget = 1500;
  double spent = 0;
  double added = 0;
  double lowThreshold = 20;
  bool lowAlerts = true;
  List<SpendingAlert> spendingAlerts = [];
  Set<String> triggeredSpendingAlerts = {};
  DateTime weekStart = _startOfWeek(DateTime.now());
  List<TransactionEntry> entries = [];
  List<WeekRecord> archivedWeeks = [];
  int weekStartsOn = DateTime.monday;
  bool ready = false;
  late final AnimationController _splashController;
  late final DateTime _splashStartedAt;

  double get remaining => weeklyBudget + added - spent;
  double get spentPercent => weeklyBudget + added <= 0
      ? 0
      : (spent / (weeklyBudget + added)).clamp(0.0, 1.0);
  static DateTime _startOfWeek(DateTime d, [int startsOn = DateTime.monday]) {
    final day = DateTime(d.year, d.month, d.day);
    final difference = (day.weekday - startsOn + 7) % 7;
    return day.subtract(Duration(days: difference));
  }

  DateTime get nextWeekStart => weekStart.add(const Duration(days: 7));

  void _addArchive(DateTime start, DateTime end, double budget) {
    if (end.isAfter(start) &&
        !archivedWeeks.any((w) => w.start == start && w.end == end)) {
      archivedWeeks.add(WeekRecord(start: start, end: end, budget: budget));
    }
  }

  void _recalculateCurrentTotals() {
    final current = entries.where((e) =>
        !e.date.isBefore(weekStart) && e.date.isBefore(nextWeekStart));
    spent = current.where((e) => e.kind == 'expense')
        .fold(0.0, (sum, e) => sum + e.amount);
    added = current.where((e) => e.kind == 'income')
        .fold(0.0, (sum, e) => sum + e.amount);
  }

  Future<void> _persistAll() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('weekStart', weekStart.toIso8601String());
    await p.setInt('weekStartsOn', weekStartsOn);
    await p.setString('archivedWeeks',
        jsonEncode(archivedWeeks.map((w) => w.toJson()).toList()));
    await p.setString(
        'transactions', jsonEncode(entries.map((e) => e.toJson()).toList()));
    await p.setDouble('spent', spent);
    await p.setDouble('added', added);
    await p.setDouble('weeklyBudget', weeklyBudget);
    await p.setString('spendingAlerts',
        jsonEncode(spendingAlerts.map((a) => a.toJson()).toList()));
    await p.setStringList(
        'triggeredSpendingAlerts', triggeredSpendingAlerts.toList());
    await p.setString('spendingAlertsWeekStart', weekStart.toIso8601String());
    await _syncWidget();
  }

  StreamSubscription<Uri?>? _widgetSubscription;

  Future<void> _initializeNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    await notifications.initialize(
      const InitializationSettings(
        android: androidInit,
      ),
    );

    final androidPlugin = notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
  }

  void _handleWidgetClick(Uri? uri) {
    if (uri == null) return;

    if (uri.host == 'add') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showTransactionForm(true);
        }
      });
    }

    if (uri.host == 'expense') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showTransactionForm(false);
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _splashStartedAt = DateTime.now();

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _load();

    HomeWidget.initiallyLaunchedFromHomeWidget().then(_handleWidgetClick);

    _widgetSubscription = HomeWidget.widgetClicked.listen(_handleWidgetClick);
  }

  @override
  void dispose() {
    _widgetSubscription?.cancel();
    _splashController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _initializeNotifications();
    final p = await SharedPreferences.getInstance();

    weekStartsOn = p.getInt('weekStartsOn') ?? DateTime.monday;
    weeklyBudget = p.getDouble('weeklyBudget') ?? 1500;
    lowThreshold = p.getDouble('lowThreshold') ?? 20;
    lowAlerts = p.getBool('lowAlerts') ?? true;
    final rawSpendingAlerts = p.getString('spendingAlerts');
    if (rawSpendingAlerts != null) {
      try {
        spendingAlerts = (jsonDecode(rawSpendingAlerts) as List)
            .map((e) => SpendingAlert.fromJson(e as Map<String, dynamic>))
            .where((a) => a.percentage >= 1 && a.percentage <= 100)
            .toList();
      } catch (_) {
        spendingAlerts = [];
      }
    }
    triggeredSpendingAlerts =
        (p.getStringList('triggeredSpendingAlerts') ?? []).toSet();

    final rawEntries = p.getString('transactions');
    if (rawEntries != null) {
      try {
        entries = (jsonDecode(rawEntries) as List)
            .map((e) => TransactionEntry.fromJson(e))
            .toList();
      } catch (_) {
        entries = [];
      }
    }

    final rawArchives = p.getString('archivedWeeks');
    if (rawArchives != null) {
      try {
        archivedWeeks = (jsonDecode(rawArchives) as List)
            .map((e) => WeekRecord.fromJson(e))
            .toList();
      } catch (_) {
        archivedWeeks = [];
      }
    }

    final savedWeek = p.getString('weekStart');
    weekStart = savedWeek == null
        ? _startOfWeek(DateTime.now(), weekStartsOn)
        : DateTime.parse(savedWeek);

    final nowWeek = _startOfWeek(DateTime.now(), weekStartsOn);
    if (nowWeek.isAfter(weekStart)) {
      // Archive every completed period, including weeks the app was not opened.
      var cursor = weekStart;
      while (cursor.isBefore(nowWeek)) {
        _addArchive(cursor, cursor.add(const Duration(days: 7)), weeklyBudget);
        cursor = cursor.add(const Duration(days: 7));
      }
      weekStart = nowWeek;
    }
    final savedAlertWeek = p.getString('spendingAlertsWeekStart');
    if (savedAlertWeek != weekStart.toIso8601String()) {
      triggeredSpendingAlerts.clear();
    }

    // Recover week records for older transactions created before archiving existed.
    for (final entry in entries.where((e) => e.date.isBefore(weekStart))) {
      final alreadyArchived = archivedWeeks.any((w) =>
          !entry.date.isBefore(w.start) && entry.date.isBefore(w.end));
      if (alreadyArchived) continue;
      final start = _startOfWeek(entry.date, weekStartsOn);
      final proposedEnd = start.add(const Duration(days: 7));
      final end = proposedEnd.isAfter(weekStart) ? weekStart : proposedEnd;
      _addArchive(start, end, weeklyBudget);
    }
    archivedWeeks.sort((a, b) => b.start.compareTo(a.start));
    _recalculateCurrentTotals();
    await _persistAll();

    const minimumSplashDuration = Duration(milliseconds: 2200);
    final elapsed = DateTime.now().difference(_splashStartedAt);
    if (elapsed < minimumSplashDuration) {
      await Future.delayed(minimumSplashDuration - elapsed);
    }
    if (mounted) {
      _splashController.stop();
      setState(() => ready = true);
    }
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('weeklyBudget', weeklyBudget);
    await p.setDouble('spent', spent);
    await p.setDouble('added', added);
    await p.setDouble('lowThreshold', lowThreshold);
    await p.setBool('lowAlerts', lowAlerts);
    await p.setString('weekStart', weekStart.toIso8601String());
    await p.setInt('weekStartsOn', weekStartsOn);
    await p.setString('archivedWeeks',
        jsonEncode(archivedWeeks.map((w) => w.toJson()).toList()));
    await p.setString(
        'transactions', jsonEncode(entries.map((e) => e.toJson()).toList()));
    await p.setString('spendingAlerts',
        jsonEncode(spendingAlerts.map((a) => a.toJson()).toList()));
    await p.setStringList(
        'triggeredSpendingAlerts', triggeredSpendingAlerts.toList());
    await p.setString('spendingAlertsWeekStart', weekStart.toIso8601String());
    await _syncWidget();
  }

  Future<void> _syncWidget() async {
    await HomeWidget.saveWidgetData<String>(
        'remaining', money.format(remaining));
    await HomeWidget.saveWidgetData<String>(
        'week_budget', money.format(weeklyBudget + added));
    await HomeWidget.saveWidgetData<String>('spent', money.format(spent));
    await HomeWidget.updateWidget(
        name: 'BudgetWidgetProvider', androidName: 'BudgetWidgetProvider');
  }

  Future<void> _editWeekStart() async {
    int selectedDay = weekStartsOn;
    const dayNames = {
      DateTime.monday: 'Monday', DateTime.tuesday: 'Tuesday',
      DateTime.wednesday: 'Wednesday', DateTime.thursday: 'Thursday',
      DateTime.friday: 'Friday', DateTime.saturday: 'Saturday',
      DateTime.sunday: 'Sunday',
    };
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, localSet) => AlertDialog(
          title: const Text('Set week start'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Choose the day your weekly budget period begins.'),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: selectedDay,
              decoration: const InputDecoration(labelText: 'Week begins on'),
              items: dayNames.entries.map((e) => DropdownMenuItem(
                value: e.key, child: Text(e.value))).toList(),
              onChanged: (v) => localSet(() => selectedDay = v ?? selectedDay),
            ),
            const SizedBox(height: 8),
            const Text('Changing this setting recalculates the current week. Your saved transactions will be kept.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, selectedDay), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result == null || result == weekStartsOn) return;

    final newStart = _startOfWeek(DateTime.now(), result);
    setState(() {
      if (newStart.isAfter(weekStart)) {
        _addArchive(weekStart, newStart, weeklyBudget);
      } else {
        // If the new boundary moves backward, shorten the most recent archive
        // so no transaction can appear in both the archive and current week.
        archivedWeeks = archivedWeeks
            .where((w) => w.start.isBefore(newStart))
            .map((w) => w.end.isAfter(newStart)
                ? WeekRecord(start: w.start, end: newStart, budget: w.budget)
                : w)
            .where((w) => w.end.isAfter(w.start))
            .toList();
      }
      weekStartsOn = result;
      weekStart = newStart;
      triggeredSpendingAlerts.clear();
      _recalculateCurrentTotals();
      archivedWeeks.sort((a, b) => b.start.compareTo(a.start));
    });
    await _save();
  }

  Future<void> _openWeeklyHistory() async {
    await Navigator.push(context, MaterialPageRoute(
      builder: (_) => WeeklyHistoryScreen(
        weeks: List<WeekRecord>.from(archivedWeeks),
        entries: entries,
        onAdd: _addHistoricalTransaction,
        onEdit: _editHistoricalTransaction,
        onDelete: _deleteHistoricalTransaction,
      ),
    ));
    if (mounted) setState(() {});
  }

  Future<void> _addHistoricalTransaction(WeekRecord week) async {
    await _showHistoricalTransactionForm(week);
  }

  Future<void> _editHistoricalTransaction(WeekRecord week, TransactionEntry entry) async {
    await _showHistoricalTransactionForm(week, existing: entry);
  }

  Future<void> _showHistoricalTransactionForm(WeekRecord week, {TransactionEntry? existing}) async {
    final amount = TextEditingController(text: existing?.amount.toStringAsFixed(2) ?? '');
    final note = TextEditingController(text: existing?.note ?? '');
    String kind = existing?.kind ?? 'expense';
    String category = existing?.category ?? 'Food';
    DateTime selectedDate = existing?.date ?? week.start;
    final incomeCats = ['Allowance', 'Gift', 'Other income'];
    final expenseCats = ['Food', 'Transport', 'School', 'Shopping', 'Bills', 'Other'];
    if (!(kind == 'income' ? incomeCats : expenseCats).contains(category)) {
      category = kind == 'income' ? 'Allowance' : 'Other';
    }

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, localSet) {
          final categories = kind == 'income' ? incomeCats : expenseCats;
          return AlertDialog(
            title: Text(existing == null ? 'Add old transaction' : 'Edit transaction'),
            content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: kind,
                decoration: const InputDecoration(labelText: 'Type'),
                items: const [
                  DropdownMenuItem(value: 'expense', child: Text('Expense')),
                  DropdownMenuItem(value: 'income', child: Text('Income')),
                ],
                onChanged: (v) => localSet(() {
                  kind = v ?? kind;
                  category = kind == 'income' ? 'Allowance' : 'Food';
                }),
              ),
              TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount (₱)', prefixText: '₱ ')),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => localSet(() => category = v ?? category),
              ),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Note (optional)')),
              const SizedBox(height: 8),
              ListTile(contentPadding: EdgeInsets.zero,
                title: const Text('Transaction date'),
                subtitle: Text(DateFormat('EEE, MMM d, yyyy').format(selectedDate)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(context: ctx, initialDate: selectedDate,
                    firstDate: week.start, lastDate: week.end.subtract(const Duration(days: 1)));
                  if (picked != null) localSet(() => selectedDate = picked);
                },
              ),
            ])),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
            ],
          );
        },
      ),
    );
    if (result != true) return;
    final value = double.tryParse(amount.text);
    if (value == null || value <= 0) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter an amount greater than zero.')));
      return;
    }
    final replacement = TransactionEntry(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      kind: kind, amount: value, category: category, note: note.text.trim(),
      date: DateTime(selectedDate.year, selectedDate.month, selectedDate.day,
        existing?.date.hour ?? 12, existing?.date.minute ?? 0),
    );
    setState(() {
      if (existing == null) {
        entries.add(replacement);
      } else {
        final index = entries.indexWhere((e) => e.id == existing.id);
        if (index >= 0) entries[index] = replacement;
      }
    });
    await _save();
  }

  Future<void> _deleteHistoricalTransaction(WeekRecord week, TransactionEntry entry) async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete transaction?'),
      content: Text('Delete ${entry.category} (${money.format(entry.amount)}) from this week?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton.tonal(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (confirmed != true) return;
    setState(() => entries.removeWhere((e) => e.id == entry.id));
    await _save();
  }

  Future<void> _checkSpendingAlerts() async {
    final availableBudget = weeklyBudget + added;
    if (availableBudget <= 0 || spent <= 0) return;

    final percentageUsed = (spent / availableBudget) * 100;
    final newlyTriggered = spendingAlerts
        .where((alert) =>
            alert.enabled &&
            percentageUsed >= alert.percentage &&
            !triggeredSpendingAlerts.contains(alert.id))
        .toList()
      ..sort((a, b) => a.percentage.compareTo(b.percentage));

    if (newlyTriggered.isEmpty) return;

    // Persist first so a restart cannot send the same threshold notification again.
    triggeredSpendingAlerts.addAll(newlyTriggered.map((a) => a.id));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'triggeredSpendingAlerts', triggeredSpendingAlerts.toList());
    await prefs.setString('spendingAlertsWeekStart', weekStart.toIso8601String());

    for (final alert in newlyTriggered) {
      final parsedId = int.tryParse(alert.id) ?? alert.id.hashCode;
      final notificationId = 100 + (parsedId.abs() % 1000000000);
      await notifications.show(
        notificationId,
        'Budget spending alert',
        'You have used ${alert.percentage.toStringAsFixed(alert.percentage % 1 == 0 ? 0 : 1)}% of your available weekly budget.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'spending_thresholds',
            'Spending threshold alerts',
            channelDescription: 'Alerts when weekly spending reaches configured percentages',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    }
  }

  Future<void> _openSpendingAlerts() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SpendingAlertsScreen(
          initialAlerts: List<SpendingAlert>.from(spendingAlerts),
          onSave: (updatedAlerts) async {
            // Editing a threshold gives that alert a fresh opportunity to trigger
            // this week; removed alerts no longer need trigger history.
            for (final updated in updatedAlerts) {
              final previous = spendingAlerts.where((a) => a.id == updated.id);
              if (previous.isNotEmpty &&
                  (previous.first.percentage - updated.percentage).abs() > 0.000001) {
                triggeredSpendingAlerts.remove(updated.id);
              }
            }
            final retainedIds = updatedAlerts.map((a) => a.id).toSet();
            triggeredSpendingAlerts.removeWhere((id) => !retainedIds.contains(id));
            setState(() => spendingAlerts = updatedAlerts);
            await _save();
          },
        ),
      ),
    );
  }

  Future<void> _addTransaction(
      {required bool isIncome,
      required double amount,
      required String category,
      required String note}) async {
    if (amount <= 0) return;
    setState(() {
      if (isIncome) {
        added += amount;
      } else {
        spent += amount;
      }
      entries.insert(
          0,
          TransactionEntry(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              kind: isIncome ? 'income' : 'expense',
              amount: amount,
              category: category,
              note: note,
              date: DateTime.now()));
    });
    await _save();
    if (!isIncome) {
      await _checkSpendingAlerts();
    }
    if (lowAlerts && remaining <= (weeklyBudget + added) * lowThreshold / 100) {
      await notifications.show(
          1,
          'Budget running low',
          'You have ${money.format(remaining)} left for this week.',
          const NotificationDetails(
              android: AndroidNotificationDetails(
                  'budget_alerts', 'Budget alerts',
                  channelDescription: 'Weekly budget warnings',
                  importance: Importance.high,
                  priority: Priority.high)));
    }
  }

  Future<void> _editBudget() async {
    final controller =
        TextEditingController(text: weeklyBudget.toStringAsFixed(2));
    final threshold =
        TextEditingController(text: lowThreshold.toStringAsFixed(0));
    final result = await showDialog<Map<String, String>>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Budget settings'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                TextField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Weekly budget (₱)')),
                TextField(
                    controller: threshold,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Low-budget warning (%)')),
                const SizedBox(height: 8),
                const Text(
                    'Example: 20 means warn when 20% or less of the weekly budget remains.',
                    style: TextStyle(fontSize: 12)),
              ]),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, {
                          'budget': controller.text,
                          'threshold': threshold.text
                        }),
                    child: const Text('Save'))
              ],
            ));
    if (result == null) return;
    final b = double.tryParse(result['budget'] ?? '');
    final t = double.tryParse(result['threshold'] ?? '');
    if (b == null || b <= 0 || t == null || t < 1 || t > 100) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Enter a valid budget and threshold (1–100%).')));
      return;
    }
    setState(() {
      weeklyBudget = b;
      lowThreshold = t;
    });
    await _save();
  }

  Future<void> _showTransactionForm(bool income) async {
    final amount = TextEditingController();
    final note = TextEditingController();
    String category = income ? 'Allowance' : 'Food';
    final cats = income
        ? ['Allowance', 'Gift', 'Other income']
        : ['Food', 'Transport', 'School', 'Shopping', 'Bills', 'Other'];
    final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (ctx) => StatefulBuilder(
              builder: (ctx, localSet) => AlertDialog(
                title: Text(income ? 'Add money' : 'Record expense'),
                content: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                      controller: amount,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Amount (₱)', prefixText: '₱ ')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                      value: category,
                      items: cats
                          .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) =>
                          localSet(() => category = v ?? category),
                      decoration: const InputDecoration(labelText: 'Category')),
                  TextField(
                      controller: note,
                      decoration:
                          const InputDecoration(labelText: 'Note (optional)')),
                ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, {
                            'amount': amount.text,
                            'category': category,
                            'note': note.text
                          }),
                      child: const Text('Save transaction'))
                ],
              ),
            ));
    if (result == null) return;
    final value = double.tryParse(result['amount'] as String);
    if (value == null || value <= 0) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Enter an amount greater than zero.')));
      return;
    }
    await _addTransaction(
        isIncome: income,
        amount: value,
        category: result['category'] as String,
        note: result['note'] as String);
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) {
      return _buildSplashScreen();
    }
    final currentTransactions = entries.where((e) =>
        !e.date.isBefore(weekStart) && e.date.isBefore(nextWeekStart)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Weekly Budget'), actions: [
        IconButton(tooltip: 'Weekly history', onPressed: _openWeeklyHistory,
            icon: const Icon(Icons.history)),
        IconButton(tooltip: 'Set week start', onPressed: _editWeekStart,
            icon: const Icon(Icons.calendar_month)),
        IconButton(tooltip: 'Spending alerts', onPressed: _openSpendingAlerts,
            icon: const Icon(Icons.notifications_active_outlined)),
        IconButton(tooltip: 'Budget settings', onPressed: _editBudget,
            icon: const Icon(Icons.tune)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
            '${DateFormat('MMM d').format(weekStart)} – ${DateFormat('MMM d, yyyy').format(weekStart.add(const Duration(days: 6)))}',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Colors.black54)),
        const SizedBox(height: 12),
        Card(
            color: appGreen,
            child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('REMAINING THIS WEEK',
                          style: TextStyle(
                              color: Colors.white70, letterSpacing: 1)),
                      const SizedBox(height: 8),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(money.format(remaining),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold))),
                      const SizedBox(height: 18),
                      ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                              value: spentPercent,
                              minHeight: 10,
                              backgroundColor: Colors.white30,
                              color: Colors.white)),
                      const SizedBox(height: 8),
                      Text(
                          '${(spentPercent * 100).round()}% of the current budget spent',
                          style: const TextStyle(color: Colors.white)),
                    ]))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _summaryCard(
                  'Weekly budget',
                  money.format(weeklyBudget + added),
                  Icons.account_balance_wallet_outlined)),
          const SizedBox(width: 10),
          Expanded(
              child: _summaryCard(
                  'Spent', money.format(spent), Icons.trending_down)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: FilledButton.icon(
                  onPressed: () => _showTransactionForm(true),
                  icon: const Icon(Icons.add),
                  label: const Text('Add money'))),
          const SizedBox(width: 10),
          Expanded(
              child: OutlinedButton.icon(
                  onPressed: () => _showTransactionForm(false),
                  icon: const Icon(Icons.remove),
                  label: const Text('Add expense'))),
        ]),
        const SizedBox(height: 24),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Usage history', style: Theme.of(context).textTheme.titleLarge),
          Text('${currentTransactions.length} entries',
              style: const TextStyle(color: Colors.black54)),
        ]),
        const SizedBox(height: 8),
        if (currentTransactions.isEmpty)
          const Card(
              child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                      'No transactions this week yet. Add money or record your first expense.')))
        else
          ...currentTransactions.map((e) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                      backgroundColor: e.kind == 'income'
                          ? const Color(0xFFDDF4E9)
                          : const Color(0xFFFFE6E3),
                      child: Icon(e.kind == 'income' ? Icons.add : Icons.remove,
                          color: e.kind == 'income'
                              ? appGreen
                              : Colors.redAccent)),
                  title: Text(e.category),
                  subtitle: Text(
                      '${DateFormat('EEE, MMM d • h:mm a').format(e.date)}${e.note.isEmpty ? '' : ' • ${e.note}'}'),
                  trailing: Text(
                      '${e.kind == 'income' ? '+' : '−'}${money.format(e.amount)}',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: e.kind == 'income'
                              ? appGreen
                              : Colors.redAccent)),
                ),
              )),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          title: const Text('Low-budget notifications'),
          subtitle: Text(
              'Warn at ${lowThreshold.toStringAsFixed(0)}% remaining or less'),
          value: lowAlerts,
          onChanged: (v) async {
            setState(() => lowAlerts = v);
            await _save();
          },
        ),
      ]),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) => Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: appGreen),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 4),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18))),
            ])),
      );
}

class SpendingAlertsScreen extends StatefulWidget {
  final List<SpendingAlert> initialAlerts;
  final Future<void> Function(List<SpendingAlert>) onSave;

  const SpendingAlertsScreen({
    super.key,
    required this.initialAlerts,
    required this.onSave,
  });

  @override
  State<SpendingAlertsScreen> createState() => _SpendingAlertsScreenState();
}

class _SpendingAlertsScreenState extends State<SpendingAlertsScreen> {
  late List<SpendingAlert> alerts;

  @override
  void initState() {
    super.initState();
    alerts = List<SpendingAlert>.from(widget.initialAlerts)
      ..sort((a, b) => a.percentage.compareTo(b.percentage));
  }

  Future<void> _commit() async {
    alerts.sort((a, b) => a.percentage.compareTo(b.percentage));
    await widget.onSave(List<SpendingAlert>.from(alerts));
  }

  Future<void> _editAlert({SpendingAlert? existing}) async {
    final controller = TextEditingController(
      text: existing == null
          ? ''
          : existing.percentage.toStringAsFixed(
              existing.percentage % 1 == 0 ? 0 : 1),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add spending alert' : 'Edit spending alert'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Spending percentage',
            suffixText: '%',
            hintText: 'For example, 35',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final percentage = double.tryParse(result);
    if (percentage == null || percentage < 1 || percentage > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid percentage from 1% to 100%.')),
      );
      return;
    }
    final duplicate = alerts.any((a) =>
        a.id != existing?.id && (a.percentage - percentage).abs() < 0.000001);
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That percentage already has an alert. Choose a unique percentage.')),
      );
      return;
    }

    setState(() {
      if (existing == null) {
        alerts.add(SpendingAlert(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          percentage: percentage,
        ));
      } else {
        final index = alerts.indexWhere((a) => a.id == existing.id);
        if (index >= 0) {
          alerts[index] = existing.copyWith(percentage: percentage);
        }
      }
    });
    await _commit();
  }

  Future<void> _deleteAlert(SpendingAlert alert) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete spending alert?'),
        content: Text('Remove the ${alert.percentage.toStringAsFixed(alert.percentage % 1 == 0 ? 0 : 1)}% spending alert?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton.tonal(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => alerts.removeWhere((a) => a.id == alert.id));
    await _commit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spending alerts')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editAlert(),
        icon: const Icon(Icons.add),
        label: const Text('Add alert'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          const Text(
            'Choose the spending percentages that should trigger a notification. Each percentage can only be used once.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 12),
          if (alerts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No spending alerts yet. Add one to get notified as you use your weekly budget.'),
              ),
            )
          else
            ...alerts.map((alert) => Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.notifications_active_outlined)),
                title: Text('${alert.percentage.toStringAsFixed(alert.percentage % 1 == 0 ? 0 : 1)}% of budget used'),
                subtitle: Text(alert.enabled ? 'Notification enabled' : 'Notification paused'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: alert.enabled,
                      onChanged: (value) async {
                        setState(() {
                          final i = alerts.indexWhere((a) => a.id == alert.id);
                          if (i >= 0) alerts[i] = alert.copyWith(enabled: value);
                        });
                        await _commit();
                      },
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _editAlert(existing: alert);
                        if (value == 'delete') _deleteAlert(alert);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ],
                ),
              ),
            )),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Alerts are triggered once per budget week when your spending reaches or passes the configured percentage. If one transaction passes several thresholds, each eligible alert is sent.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WeeklyHistoryScreen extends StatefulWidget {
  final List<WeekRecord> weeks;
  final List<TransactionEntry> entries;
  final Future<void> Function(WeekRecord) onAdd;
  final Future<void> Function(WeekRecord, TransactionEntry) onEdit;
  final Future<void> Function(WeekRecord, TransactionEntry) onDelete;

  const WeeklyHistoryScreen({super.key, required this.weeks, required this.entries,
    required this.onAdd, required this.onEdit, required this.onDelete});

  @override
  State<WeeklyHistoryScreen> createState() => _WeeklyHistoryScreenState();
}

class _WeeklyHistoryScreenState extends State<WeeklyHistoryScreen> {
  List<TransactionEntry> _weekEntries(WeekRecord week) => widget.entries.where((e) =>
    !e.date.isBefore(week.start) && e.date.isBefore(week.end)).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

  @override
  Widget build(BuildContext context) {
    final weeks = [...widget.weeks]..sort((a, b) => b.start.compareTo(a.start));
    return Scaffold(
      appBar: AppBar(title: const Text('Weekly History')),
      body: weeks.isEmpty
        ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No previous weeks have been archived yet. Your completed weeks will appear here.')))
        : ListView.builder(padding: const EdgeInsets.all(16), itemCount: weeks.length, itemBuilder: (context, index) {
            final week = weeks[index];
            final transactions = _weekEntries(week);
            final income = transactions.where((e) => e.kind == 'income').fold(0.0, (s, e) => s + e.amount);
            final expenses = transactions.where((e) => e.kind == 'expense').fold(0.0, (s, e) => s + e.amount);
            final remaining = week.budget + income - expenses;
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                key: PageStorageKey(week.start.toIso8601String()),
                title: Text('${DateFormat('MMM d').format(week.start)} – ${DateFormat('MMM d, yyyy').format(week.end.subtract(const Duration(days: 1)))}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Budget ${money.format(week.budget)}  •  Spent ${money.format(expenses)}  •  Remaining ${money.format(remaining)}'),
                children: [
                  Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Added: ${money.format(income)}'),
                    Text('${transactions.length} transactions'),
                  ])),
                  Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(right: 12), child: TextButton.icon(
                    onPressed: () async { await widget.onAdd(week); if (mounted) setState(() {}); },
                    icon: const Icon(Icons.add), label: const Text('Add transaction')))),
                  if (transactions.isEmpty)
                    const Padding(padding: EdgeInsets.all(16), child: Text('No transactions recorded for this week.'))
                  else ...transactions.map((entry) => ListTile(
                    leading: Icon(entry.kind == 'income' ? Icons.add_circle : Icons.remove_circle,
                      color: entry.kind == 'income' ? appGreen : Colors.redAccent),
                    title: Text(entry.category),
                    subtitle: Text('${DateFormat('EEE, MMM d').format(entry.date)}${entry.note.isEmpty ? '' : ' • ${entry.note}'}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('${entry.kind == 'income' ? '+' : '−'}${money.format(entry.amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: entry.kind == 'income' ? appGreen : Colors.redAccent)),
                      PopupMenuButton<String>(onSelected: (value) async {
                        if (value == 'edit') await widget.onEdit(week, entry);
                        if (value == 'delete') await widget.onDelete(week, entry);
                        if (mounted) setState(() {});
                      }, itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ]),
                    ]),
                  )),
                ],
              ),
            );
          }),
    );
  }
}

