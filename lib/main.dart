import 'package:flutter/material.dart';

import 'backup.dart';
import 'screens/analysis.dart';
import 'screens/bank_messages.dart';
import 'screens/dashboard.dart';
import 'screens/loan_form.dart';
import 'screens/loans.dart';
import 'screens/transaction_form.dart';
import 'sms.dart';
import 'store.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  await store.load();
  runApp(ExpenseApp(store));
}

class ExpenseApp extends StatelessWidget {
  const ExpenseApp(this.store, {super.key});

  final Store store;

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B6B4F),
      brightness: brightness,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Expense Tracker',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: HomeShell(store),
  );
}

/// The frame around the three tabs. It also looks for new bank messages when the
/// app opens, when the user comes back to it, and when an SMS arrives.
class HomeShell extends StatefulWidget {
  const HomeShell(this.store, {super.key});

  final Store store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final AppLifecycleListener _lifecycle;
  int _tab = 0;

  void _scan() => scanMessages(widget.store);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _scan);
    onNewSms(_scan);
    _scan();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(const ['Overview', 'Analysis', 'Friends'][_tab]),
          actions: [
            IconButton(
              tooltip: 'Bank messages',
              onPressed: () => openScreen(context, BankMessages(store)),
              icon: Badge(
                isLabelVisible: store.pending.isNotEmpty,
                label: Text('${store.pending.length}'),
                child: const Icon(Icons.sms_outlined),
              ),
            ),
            PopupMenuButton<void>(
              tooltip: 'More',
              itemBuilder: (_) => [
                PopupMenuItem(
                  onTap: () => saveBackup(context, store),
                  child: const Text('Back up'),
                ),
                PopupMenuItem(
                  onTap: () => restoreBackup(context, store),
                  child: const Text('Restore a backup'),
                ),
              ],
            ),
          ],
        ),
        body: switch (_tab) {
          0 => Dashboard(store),
          1 => Analysis(store),
          _ => Loans(store),
        },
        floatingActionButton: switch (_tab) {
          0 => FloatingActionButton.extended(
            onPressed: () => openScreen(context, TransactionForm(store)),
            icon: const Icon(Icons.add),
            label: const Text('Add transaction'),
          ),
          2 => FloatingActionButton.extended(
            onPressed: () => openScreen(context, LoanForm(store)),
            icon: const Icon(Icons.add),
            label: const Text('Add loan'),
          ),
          _ => null,
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (tab) => setState(() => _tab = tab),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart),
              label: 'Analysis',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Friends',
            ),
          ],
        ),
      ),
    );
  }
}
