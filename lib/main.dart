import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config/app_config.dart';
import 'services/api_client.dart';
import 'screens/attendance_screen.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  final config = await AppConfig.load();
  runApp(MyApp(config: config));
}

class UserSession {
  final String name;
  final String email;
  const UserSession({required this.name, required this.email});
}

class AttendanceRecord {
  final String type;
  final DateTime timestamp;
  const AttendanceRecord({required this.type, required this.timestamp});
}

class MyApp extends StatelessWidget {
  final AppConfig config;

  const MyApp({Key? key, required this.config}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(seedColor: config.primaryColor);
    return MaterialApp(
      title: config.appName,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: RootShell(config: config),
    );
  }
}

class RootShell extends StatefulWidget {
  final AppConfig config;
  const RootShell({Key? key, required this.config}) : super(key: key);

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  UserSession? _user;
  ApiClient? _apiClient;
  final List<AttendanceRecord> _history = [];
  String _statusMessage = 'Belum ada aktivitas';

  @override
  void initState() {
    super.initState();
    _loadSession();
    if (widget.config.api != null) {
      _apiClient = ApiClient(apiConfig: widget.config.api!);
    }
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(AppConstants.keyIsLoggedIn) ?? false;
    if (isLoggedIn) {
      final name = prefs.getString(AppConstants.keyUserName) ?? 'User';
      final email = prefs.getString(AppConstants.keyUserEmail) ?? '';
      setState(() {
        _user = UserSession(name: name, email: email);
      });

      if (_apiClient != null) {
        final token = await _apiClient!.getStoredToken();
        if (token != null) {
          _apiClient!.setToken(token);
        }
      }
    }
  }

  Future<void> _handleLogin(String email, String password) async {
    // Try API login if available
    if (_apiClient != null) {
      final result = await _apiClient!.login(email, password);
      if (result != null && result['user'] != null) {
        final userData = result['user'];
        final user = UserSession(
          name: userData['name'] ?? email.split('@').first,
          email: userData['email'] ?? email,
        );
        
        // Save to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(AppConstants.keyIsLoggedIn, true);
        await prefs.setString(AppConstants.keyUserName, user.name);
        await prefs.setString(AppConstants.keyUserEmail, user.email);
        
        setState(() => _user = user);
        return;
      }
    }

    // Fallback: simple local login
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyIsLoggedIn, true);
    await prefs.setString(AppConstants.keyUserName, email.split('@').first);
    await prefs.setString(AppConstants.keyUserEmail, email);

    final user = UserSession(
      name: email.isNotEmpty ? email.split('@').first : 'User',
      email: email,
    );
    setState(() => _user = user);
  }

  Future<void> _handleLogout() async {
    if (_apiClient != null) {
      await _apiClient!.logout();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    setState(() {
      _user = null;
      _history.clear();
      _statusMessage = 'Belum ada aktivitas';
    });
  }

  void _recordAttendance(String type) {
    final record = AttendanceRecord(type: type, timestamp: DateTime.now());
    setState(() {
      _history.insert(0, record);
      _statusMessage = 'Terakhir $type pada ${record.timestamp.toLocal()}';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_user == null) {
      return LoginPage(onLogin: _handleLogin, config: widget.config);
    }
    return HomePage(
      config: widget.config,
      user: _user!,
      statusMessage: _statusMessage,
      history: _history,
      onLogout: _handleLogout,
      onRecord: _recordAttendance,
      apiClient: _apiClient,
    );
  }
}

class LoginPage extends StatefulWidget {
  final void Function(String email, String password) onLogin;
  final AppConfig config;
  const LoginPage({Key? key, required this.onLogin, required this.config}) : super(key: key);

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    widget.onLogin(_emailController.text.trim(), _passwordController.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.config.appName)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Masuk', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              decoration: InputDecoration(
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              obscureText: _obscure,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Login'),
            ),
            const SizedBox(height: 16),
            Text('Kode institusi: ${widget.config.institutionCode}'),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final AppConfig config;
  final ApiClient? apiClient;
  final UserSession user;
  final String statusMessage;
  final List<AttendanceRecord> history;
  final VoidCallback onLogout;
  final void Function(String type) onRecord;

  const HomePage({
    Key? key,
    required this.config,
    this.apiClient,
    required this.user,
    required this.statusMessage,
    required this.history,
    required this.onLogout,
    required this.onRecord,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(config.appName),
        actions: [
          IconButton(onPressed: onLogout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text('Halo, ${user.name}', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text('Institusi: ${config.institutionCode}'),
            const SizedBox(height: 8),
            Text(statusMessage),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _openAttendance(context),
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Absensi'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openHistory(context),
                  icon: const Icon(Icons.history),
                  label: const Text('Riwayat'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Fitur aktif', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...config.features.entries.map((e) => Text('${e.key}: ${e.value}')),
            const SizedBox(height: 24),
            if (history.isNotEmpty)
              ...history.take(3).map((r) => ListTile(
                    leading: Icon(r.type == 'Check-in' ? Icons.login : Icons.logout),
                    title: Text(r.type),
                    subtitle: Text(r.timestamp.toLocal().toString()),
                  )),
          ],
        ),
      ),
    );
  }

  Future<void> _openAttendance(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AttendanceScreen(
        config: config,
        apiClient: apiClient,
      ),
    ));
  }

  Future<void> _openHistory(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HistoryPage(records: history),
    ));
  }
}

class HistoryPage extends StatelessWidget {
  final List<AttendanceRecord> records;
  const HistoryPage({Key? key, required this.records}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Absensi')),
      body: records.isEmpty
          ? const Center(child: Text('Belum ada riwayat'))
          : ListView.builder(
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                return ListTile(
                  leading: Icon(record.type == 'Check-in' ? Icons.login : Icons.logout),
                  title: Text(record.type),
                  subtitle: Text(record.timestamp.toLocal().toString()),
                );
              },
            ),
    );
  }
}