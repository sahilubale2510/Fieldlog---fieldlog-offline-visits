import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:path_provider/path_provider.dart';

import 'screens.dart';
import 'visits.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) Hive.init((await getApplicationDocumentsDirectory()).path);
  final visits = await Hive.openBox<Map>('visits');
  final demo = kIsWeb ? await Hive.openBox<bool>('demo') : null;
  runApp(FieldLog(visits, demo));
}

class FieldLog extends StatefulWidget {
  const FieldLog(this.visits, this.demo, {super.key});
  final Box<Map> visits;
  final Box<bool>? demo;

  @override
  State<FieldLog> createState() => _FieldLogState();
}

class _FieldLogState extends State<FieldLog> with WidgetsBindingObserver {
  late final VisitLog log;
  late final StreamSubscription<List<ConnectivityResult>> subscription;
  late final Timer clock;
  bool connected = false;
  bool simulateOffline = false;
  bool get online => connected && !simulateOffline;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    simulateOffline = widget.demo?.get('offline') ?? false;
    log = VisitLog(widget.visits, sendToStub);
    subscription = Connectivity().onConnectivityChanged.listen(
      updateConnection,
    );
    checkConnection();
    clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  // The stub only acknowledges receipt. No shop information leaves the device.
  Future<void> sendToStub(int id, Visit visit) async {
    if (!online) throw Exception('Offline');
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!online) throw Exception('Connection lost');
  }

  void updateConnection(List<ConnectivityResult> results) {
    if (!mounted) return;
    setState(
      () => connected = results.any((r) => r != ConnectivityResult.none),
    );
    if (online) unawaited(log.sync());
  }

  Future<void> checkConnection() async {
    updateConnection(await Connectivity().checkConnectivity());
  }

  void toggleDemo(bool enable) {
    setState(() => simulateOffline = !enable);
    unawaited(widget.demo!.put('offline', simulateOffline));
    if (online) unawaited(log.sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkConnection();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    clock.cancel();
    subscription.cancel();
    log.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FieldLog',
      debugShowCheckedModeBanner: false,
      theme: fieldTheme,
      builder: (_, child) => ColoredBox(
        color: const Color(0xffe6ece9),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
      home: TodayScreen(
        log: log,
        online: online,
        onToggle: kIsWeb && connected ? toggleDemo : null,
      ),
    );
  }
}
