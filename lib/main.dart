import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RailFastApp());
}

class RailFastApp extends StatelessWidget {
  const RailFastApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF16A36A);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RailFast BD',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF0B1110),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF101B17)),
        cardTheme: const CardThemeData(color: Color(0xFF14211B), elevation: 0),
      ),
      home: const HomeScreen(),
    );
  }
}

class TripDraft {
  TripDraft({
    required this.from,
    required this.to,
    required this.date,
    required this.train,
    required this.travelClass,
    required this.passengers,
    required this.preference,
    required this.createdAt,
  });

  final String from;
  final String to;
  final String date;
  final String train;
  final String travelClass;
  final int passengers;
  final String preference;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'date': date,
        'train': train,
        'travelClass': travelClass,
        'passengers': passengers,
        'preference': preference,
        'createdAt': createdAt,
      };

  factory TripDraft.fromJson(Map<String, dynamic> json) => TripDraft(
        from: json['from'] as String? ?? '',
        to: json['to'] as String? ?? '',
        date: json['date'] as String? ?? '',
        train: json['train'] as String? ?? 'Any available train',
        travelClass: json['travelClass'] as String? ?? 'Shovon',
        passengers: json['passengers'] as int? ?? 1,
        preference: json['preference'] as String? ?? 'Window first',
        createdAt: json['createdAt'] as String? ?? '',
      );
}

class TripStore {
  static const _key = 'railfast_trips_v1';

  static Future<List<TripDraft>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(TripDraft.fromJson)
          .toList()
          .reversed
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(TripDraft trip) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load();
    final all = [trip, ...current.reversed];
    await prefs.setString(_key, jsonEncode(all.map((e) => e.toJson()).toList()));
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  List<TripDraft> _trips = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final trips = await TripStore.load();
    if (mounted) setState(() => _trips = trips);
  }

  Future<void> _newTrip() async {
    final trip = await Navigator.of(context).push<TripDraft>(
      MaterialPageRoute(builder: (_) => const TripFormScreen()),
    );
    if (trip != null) {
      await TripStore.save(trip);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Journey saved. You can now open official booking.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(trips: _trips, onCreate: _newTrip, onOpenRailway: _openRailway),
      _HistoryScreen(trips: _trips),
      const SettingsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.train_rounded), SizedBox(width: 9), Text('RailFast BD')]),
      ),
      body: pages[_tab],
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: _newTrip,
              icon: const Icon(Icons.add),
              label: const Text('Plan journey'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }

  Future<void> _openRailway() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RailwayWebScreen()));
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.trips, required this.onCreate, required this.onOpenRailway});
  final List<TripDraft> trips;
  final VoidCallback onCreate;
  final VoidCallback onOpenRailway;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(colors: [Color(0xFF176B4C), Color(0xFF123A2C)]),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('A smarter way to prepare your train journey', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Plan your trip, keep your details ready and continue securely on the official Railway website.'),
          ]),
        ),
        const SizedBox(height: 16),
        _ActionTile(icon: Icons.edit_road, title: 'Plan a journey', subtitle: 'Route, date, train, class and passengers', onTap: onCreate),
        const SizedBox(height: 10),
        _ActionTile(icon: Icons.open_in_browser, title: 'Open official booking', subtitle: 'Sign in and complete booking on Railway', onTap: onOpenRailway),
        const SizedBox(height: 22),
        Text('Saved journeys', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (trips.isEmpty)
          const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('No saved journeys yet. Tap “Plan journey” to get started.')))
        else
          ...trips.take(3).map((trip) => _TripCard(trip: trip)),
        const SizedBox(height: 16),
        const _NoticeCard(),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(backgroundColor: const Color(0xFF245A43), child: Icon(icon, color: Colors.white)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard();
  @override
  Widget build(BuildContext context) => Card(
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.verified_user_outlined, color: Color(0xFF69D6A0)),
            SizedBox(width: 12),
            Expanded(child: Text('RailFast BD does not store your Railway password or OTP. You remain in control of login, verification and payment. Live availability and seat holds are only shown when confirmed by the official website.')),
          ]),
        ),
      );
}

class TripFormScreen extends StatefulWidget {
  const TripFormScreen({super.key});
  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends State<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _train = TextEditingController(text: 'Any available train');
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  int _passengers = 1;
  String _class = 'Shovon';
  String _preference = 'Window seats first';
  bool _fallback = true;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _train.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(DateTime.now()) ? DateTime.now() : _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final trip = TripDraft(
      from: _from.text.trim(),
      to: _to.text.trim(),
      date: '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
      train: _train.text.trim().isEmpty ? 'Any available train' : _train.text.trim(),
      travelClass: _class,
      passengers: _passengers,
      preference: '$_preference${_fallback ? ' • allow another bogie' : ''}',
      createdAt: DateTime.now().toIso8601String(),
    );
    Navigator.pop(context, trip);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Plan journey')),
        body: Form(
          key: _formKey,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _from, decoration: const InputDecoration(labelText: 'From station', prefixIcon: Icon(Icons.trip_origin)), validator: (v) => v == null || v.trim().isEmpty ? 'Enter departure station' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _to, decoration: const InputDecoration(labelText: 'To station', prefixIcon: Icon(Icons.location_on_outlined)), validator: (v) => v == null || v.trim().isEmpty ? 'Enter destination station' : null),
            const SizedBox(height: 12),
            Card(child: ListTile(leading: const Icon(Icons.calendar_month), title: const Text('Journey date'), subtitle: Text(_date.toLocal().toString().split(' ').first), trailing: const Icon(Icons.edit_calendar), onTap: _pickDate)),
            const SizedBox(height: 12),
            TextFormField(controller: _train, decoration: const InputDecoration(labelText: 'Preferred train (optional)', prefixIcon: Icon(Icons.train))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _class,
              decoration: const InputDecoration(labelText: 'Class'),
              items: const ['Shovon', 'Shovon Chair', 'First Seat', 'First Berth', 'Snigdha', 'AC Seat', 'AC Berth'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() => _class = v); },
            ),
            const SizedBox(height: 12),
            Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Row(children: [const Expanded(child: Text('Passengers (maximum 4)', style: TextStyle(fontWeight: FontWeight.w600))), IconButton(onPressed: _passengers > 1 ? () => setState(() => _passengers--) : null, icon: const Icon(Icons.remove_circle_outline)), Text('$_passengers', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), IconButton(onPressed: _passengers < 4 ? () => setState(() => _passengers++) : null, icon: const Icon(Icons.add_circle_outline))]))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _preference,
              decoration: const InputDecoration(labelText: 'Seat preference'),
              items: const ['Window seats first', 'Adjacent seats first', 'Any available seats'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() => _preference = v); },
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Allow another bogie if needed'), subtitle: const Text('A preference only; actual allocation depends on official availability.'), value: _fallback, onChanged: (v) => setState(() => _fallback = v)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: const Text('Save journey')),
          ]),
        ),
      );
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});
  final TripDraft trip;
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const Icon(Icons.train),
          title: Text('${trip.from} → ${trip.to}', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${trip.date} • ${trip.travelClass} • ${trip.passengers} passenger(s)\n${trip.preference}'),
          isThreeLine: true,
        ),
      );
}

class _HistoryScreen extends StatelessWidget {
  const _HistoryScreen({required this.trips});
  final List<TripDraft> trips;
  @override
  Widget build(BuildContext context) => trips.isEmpty
      ? const Center(child: Text('Your saved journeys will appear here.'))
      : ListView(padding: const EdgeInsets.all(16), children: trips.map((t) => _TripCard(trip: t)).toList());
}


class RailwayWebScreen extends StatefulWidget {
  const RailwayWebScreen({super.key});
  @override
  State<RailwayWebScreen> createState() => _RailwayWebScreenState();
}

class _RailwayWebScreenState extends State<RailwayWebScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _inspecting = false;
  String _pageTitle = 'Official Railway website';
  String _report = '';
  String _pageUrl = 'https://eticket.railway.gov.bd/login';

  static const String _inspectionScript = r"""
(() => {
  const clean = (s) => (s || '').replace(/\s+/g, ' ').trim().slice(0, 120);
  const redact = (s) => clean(s)
    .replace(/[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}/gi, '[email hidden]')
    .replace(/(?:\+?88)?01[3-9]\d{8}\b/g, '[phone hidden]')
    .replace(/\b\d{10,17}\b/g, '[number hidden]');
  const visible = (el) => {
    const r = el.getBoundingClientRect();
    const st = window.getComputedStyle(el);
    return r.width > 0 && r.height > 0 && st.visibility !== 'hidden' &&
      st.display !== 'none' && Number(st.opacity || 1) > 0;
  };
  const labelFor = (el) => {
    const aria = el.getAttribute('aria-label');
    const title = el.getAttribute('title');
    const placeholder = el.getAttribute('placeholder');
    const id = el.id;
    let label = '';
    if (id) {
      const l = document.querySelector('label[for="' + CSS.escape(id) + '"]');
      if (l) label = l.innerText;
    }
    if (!label && el.closest('label')) label = el.closest('label').innerText;
    const text = el.tagName === 'INPUT' || el.tagName === 'TEXTAREA'
      ? '' : (el.innerText || el.textContent || '');
    return redact(aria || label || placeholder || title || text || el.getAttribute('name') || '');
  };
  const selectors = 'button,a,input,select,textarea,[role="button"],[role="radio"],[role="checkbox"],[onclick]';
  const elements = Array.from(document.querySelectorAll(selectors))
    .filter(visible).slice(0, 250).map((el, i) => {
      const r = el.getBoundingClientRect();
      const type = el.getAttribute('type') || '';
      const href = el.tagName === 'A' ? (el.getAttribute('href') || '') : '';
      const safeHref = href ? (() => {
        try { const u = new URL(href, location.href); return u.origin + u.pathname; }
        catch (_) { return '[nonstandard link]'; }
      })() : '';
      return {
        index: i,
        tag: el.tagName.toLowerCase(),
        type: type,
        id: clean(el.id),
        name: clean(el.getAttribute('name')),
        role: clean(el.getAttribute('role')),
        label: labelFor(el),
        className: clean(typeof el.className === 'string' ? el.className : ''),
        link: safeHref,
        bounds: { x: Math.round(r.x), y: Math.round(r.y),
                  width: Math.round(r.width), height: Math.round(r.height) }
      };
    });
  const headings = Array.from(document.querySelectorAll('h1,h2,h3'))
    .filter(visible).slice(0, 30).map(e => redact(e.innerText || e.textContent || ''));
  const bodyText = redact(document.body ? document.body.innerText : '').slice(0, 2500);
  return JSON.stringify({
    reportVersion: 1,
    page: { title: document.title, origin: location.origin, path: location.pathname },
    viewport: { width: innerWidth, height: innerHeight },
    headings: headings,
    controls: elements,
    visibleTextPreview: bodyText,
    note: 'Input values, password fields, OTP values, cookies, storage and session tokens are not collected.'
  });
})()
""";

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (url) {
          if (!mounted) return;
          setState(() { _loading = true; _pageUrl = _safeUrl(url); });
        },
        onPageFinished: (url) async {
          final title = await _controller.getTitle();
          if (!mounted) return;
          setState(() {
            _loading = false;
            _pageTitle = title ?? 'Official Railway website';
            _pageUrl = _safeUrl(url);
          });
        },
        onWebResourceError: (error) {
          if (!mounted) return;
          setState(() => _loading = false);
        },
      ))
      ..loadRequest(Uri.parse('https://eticket.railway.gov.bd/login'));
  }

  String _safeUrl(String raw) {
    try {
      final uri = Uri.parse(raw);
      return '${uri.scheme}://${uri.host}${uri.path}';
    } catch (_) {
      return 'URL unavailable';
    }
  }

  Future<bool> _back() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  Future<void> _inspectPage() async {
    if (_inspecting) return;
    setState(() => _inspecting = true);
    try {
      final raw = await _controller.runJavaScriptReturningResult(_inspectionScript);
      String decoded = raw.toString();
      // Android WebView may return a JSON string wrapped in quotes.
      try {
        final first = jsonDecode(decoded);
        if (first is String) decoded = first;
      } catch (_) {}
      final parsed = jsonDecode(decoded);
      final pretty = const JsonEncoder.withIndent('  ').convert(parsed);
      if (!mounted) return;
      setState(() => _report = pretty);
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Page inspection report', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Review the sanitized report before sharing. Input values and login secrets are excluded.'),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Theme.of(sheetContext).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                      child: SingleChildScrollView(child: SelectableText(pretty, style: const TextStyle(fontFamily: 'monospace', fontSize: 11))),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      await SharePlus.instance.share(ShareParams(
                        text: 'RailFast BD sanitized page inspection\nPage: $_pageUrl\n\n$pretty',
                        subject: 'RailFast BD page inspection report',
                      ));
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('Share report'),
                  ),
                  TextButton(onPressed: () => Navigator.pop(sheetContext), child: const Text('Close')),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Inspection failed: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _inspecting = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (!didPop && await _back() && mounted) Navigator.pop(context);
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(_pageTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(tooltip: 'Inspect current page', onPressed: _inspecting ? null : _inspectPage, icon: _inspecting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.manage_search)),
              IconButton(tooltip: 'Reload', onPressed: () => _controller.reload(), icon: const Icon(Icons.refresh)),
            ],
          ),
          body: Column(
            children: [
              if (_loading) const LinearProgressIndicator(),
              Expanded(child: WebViewWidget(controller: _controller)),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Row(
                  children: [
                    const Icon(Icons.privacy_tip_outlined, size: 16),
                    const SizedBox(width: 7),
                    const Expanded(child: Text('Inspect Page creates a sanitized structure report; it does not capture passwords or OTPs.', style: TextStyle(fontSize: 11))),
                    TextButton(onPressed: _inspecting ? null : _inspectPage, child: const Text('INSPECT')),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _storage = FlutterSecureStorage();
  final _token = TextEditingController();
  final _chat = TextEditingController();
  bool _showToken = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _token.text = await _storage.read(key: 'telegram_bot_token') ?? '';
    _chat.text = await _storage.read(key: 'telegram_chat_id') ?? '';
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _save() async {
    await _storage.write(key: 'telegram_bot_token', value: _token.text.trim());
    await _storage.write(key: 'telegram_chat_id', value: _chat.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Telegram settings saved securely on this device.')));
  }

  Future<void> _testTelegram() async {
    final token = _token.text.trim();
    final chat = _chat.text.trim();
    if (token.isEmpty || chat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter both Telegram fields first.')));
      return;
    }
    try {
      final uri = Uri.parse('https://api.telegram.org/bot$token/sendMessage');
      final response = await http.post(uri, body: {'chat_id': chat, 'text': 'RailFast BD test notification. Telegram connection is working.'}).timeout(const Duration(seconds: 15));
      if (!mounted) return;
      final ok = response.statusCode == 200;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok ? 'Telegram test sent.' : 'Telegram returned status ${response.statusCode}. Check your settings.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not connect to Telegram. Check your internet connection.')));
    }
  }

  @override
  void dispose() {
    _token.dispose();
    _chat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !_ready
      ? const Center(child: CircularProgressIndicator())
      : ListView(padding: const EdgeInsets.all(16), children: [
          Text('Telegram notifications', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Optional. Create your own Telegram bot and enter its token and your chat ID. These values are stored in Android secure storage.'),
          const SizedBox(height: 16),
          TextField(controller: _token, obscureText: !_showToken, decoration: InputDecoration(labelText: 'Bot token', suffixIcon: IconButton(onPressed: () => setState(() => _showToken = !_showToken), icon: Icon(_showToken ? Icons.visibility_off : Icons.visibility)))),
          const SizedBox(height: 12),
          TextField(controller: _chat, decoration: const InputDecoration(labelText: 'Chat ID')),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save Telegram settings')),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: _testTelegram, icon: const Icon(Icons.send), label: const Text('Send test notification')),
          const SizedBox(height: 24),
          const _NoticeCard(),
        ]);
}
