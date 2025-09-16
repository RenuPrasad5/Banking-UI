import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'env.dart';

void main() {
  runApp(const BankingApp());
}

class BankingApp extends StatelessWidget {
  const BankingApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Banking',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final TabController _controller = TabController(length: 4, vsync: this);
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Banking Web'), bottom: TabBar(
        controller: _controller,
        tabs: const [
          Tab(text: 'Customers'),
          Tab(text: 'Accounts'),
          Tab(text: 'Transact'),
          Tab(text: 'Transactions'),
        ],
      )),
      body: TabBarView(
        controller: _controller,
        children: const [
          CustomersTab(),
          AccountsTab(),
          TransactTab(),
          TransactionsTab(),
        ],
      ),
    );
  }
}

class ApiResponse {
  final String message;
  final dynamic data;
  ApiResponse({required this.message, this.data});
  factory ApiResponse.fromJson(Map<String, dynamic> json) =>
      ApiResponse(message: json['message'] ?? '', data: json['data']);
}

class ApiClient {
  final String base = apiBaseUrl;
  Map<String, String> get _jsonHeaders => {'Content-Type': 'application/json'};

  Future<ApiResponse> getJson(String path) async {
    final res = await http.get(Uri.parse('$base$path'));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse.fromJson(json.decode(res.body));
    }
    throw Exception('GET $path failed: ${res.statusCode} ${res.body}');
  }

  Future<ApiResponse> postForm(String path, Map<String, String> params) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: params);
    final res = await http.post(uri);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse.fromJson(json.decode(res.body));
    }
    throw Exception('POST $path failed: ${res.statusCode} ${res.body}');
  }

  Future<ApiResponse> postJson(String path, Map<String, dynamic> body) async {
    final res = await http.post(Uri.parse('$base$path'),
        headers: _jsonHeaders, body: json.encode(body));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return ApiResponse.fromJson(json.decode(res.body));
    }
    throw Exception('POST $path failed: ${res.statusCode} ${res.body}');
  }
}

final api = ApiClient();

class CustomersTab extends StatefulWidget {
  const CustomersTab({super.key});
  @override
  State<CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<CustomersTab> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  List<dynamic> _customers = [];
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await api.getJson('/api/customers');
      setState(() => _customers = (res.data as List<dynamic>?) ?? []);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    if (_name.text.isEmpty || _email.text.isEmpty) return;
    await api.postForm('/api/customers', {
      'name': _name.text,
      'email': _email.text,
    });
    _name.clear();
    _email.clear();
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Expanded(child: TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _email, decoration: const InputDecoration(labelText: 'Email'))),
          const SizedBox(width: 12),
          FilledButton(onPressed: _create, child: const Text('Create')),
          const SizedBox(width: 12),
          OutlinedButton(onPressed: _load, child: const Text('Refresh')),
        ]),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: ListView.separated(
            itemCount: _customers.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final c = _customers[i] as Map<String, dynamic>;
              return ListTile(
                title: Text(c['name']?.toString() ?? ''),
                subtitle: Text('ID: ${c['id']}, Email: ${c['email']}'),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class AccountsTab extends StatefulWidget {
  const AccountsTab({super.key});
  @override
  State<AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<AccountsTab> {
  final TextEditingController _customerId = TextEditingController();
  final TextEditingController _initial = TextEditingController(text: '0');
  List<dynamic> _accounts = [];
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await api.getJson('/api/accounts/accounts');
      setState(() => _accounts = (res.data as List<dynamic>?) ?? []);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final cid = int.tryParse(_customerId.text);
    final init = double.tryParse(_initial.text);
    if (cid == null || init == null) return;
    await api.postJson('/api/accounts/accounts', {
      'customerId': cid,
      'initialDeposit': init,
    });
    _customerId.clear();
    _initial.text = '0';
    await _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Expanded(child: TextField(controller: _customerId, decoration: const InputDecoration(labelText: 'Customer ID'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _initial, decoration: const InputDecoration(labelText: 'Initial Deposit'))),
          const SizedBox(width: 12),
          FilledButton(onPressed: _create, child: const Text('Create')),
          const SizedBox(width: 12),
          OutlinedButton(onPressed: _load, child: const Text('Refresh')),
        ]),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: ListView.separated(
            itemCount: _accounts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final a = _accounts[i] as Map<String, dynamic>;
              return ListTile(
                title: Text('Acc: ${a['accountNumber']}'),
                subtitle: Text('ID: ${a['id']}, Balance: ${a['balance']}'),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class TransactTab extends StatefulWidget {
  const TransactTab({super.key});
  @override
  State<TransactTab> createState() => _TransactTabState();
}

class _TransactTabState extends State<TransactTab> {
  final TextEditingController _acc = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _from = TextEditingController();
  final TextEditingController _to = TextEditingController();
  bool _busy = false;
  String _msg = '';

  Future<void> _do(String type) async {
    setState(() { _busy = true; _msg = ''; });
    try {
      if (type == 'deposit') {
        await api.postForm('/api/accounts/accounts/${_acc.text}/deposit', {
          'amount': _amount.text,
        });
        _msg = 'Deposited';
      } else if (type == 'withdraw') {
        await api.postForm('/api/accounts/accounts/${_acc.text}/withdraw', {
          'amount': _amount.text,
        });
        _msg = 'Withdrawn';
      } else if (type == 'transfer') {
        await api.postJson('/api/accounts/transfer', {
          'fromAccount': _from.text,
          'toAccount': _to.text,
          'amount': double.tryParse(_amount.text) ?? 0,
        });
        _msg = 'Transferred';
      }
    } catch (e) {
      _msg = 'Error: $e';
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const Align(alignment: Alignment.centerLeft, child: Text('Deposit / Withdraw', style: TextStyle(fontWeight: FontWeight.bold))),
        Row(children: [
          Expanded(child: TextField(controller: _acc, decoration: const InputDecoration(labelText: 'Account Number'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _amount, decoration: const InputDecoration(labelText: 'Amount'))),
          const SizedBox(width: 12),
          FilledButton(onPressed: _busy ? null : () => _do('deposit'), child: const Text('Deposit')),
          const SizedBox(width: 8),
          FilledButton(onPressed: _busy ? null : () => _do('withdraw'), child: const Text('Withdraw')),
        ]),
        const SizedBox(height: 24),
        const Align(alignment: Alignment.centerLeft, child: Text('Transfer', style: TextStyle(fontWeight: FontWeight.bold))),
        Row(children: [
          Expanded(child: TextField(controller: _from, decoration: const InputDecoration(labelText: 'From Account'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _to, decoration: const InputDecoration(labelText: 'To Account'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: _amount, decoration: const InputDecoration(labelText: 'Amount'))),
          const SizedBox(width: 12),
          FilledButton(onPressed: _busy ? null : () => _do('transfer'), child: const Text('Transfer')),
        ]),
        const SizedBox(height: 12),
        if (_busy) const LinearProgressIndicator(),
        if (_msg.isNotEmpty) Text(_msg),
      ]),
    );
  }
}

class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key});
  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  List<dynamic> _tx = [];
  bool _loading = false;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await api.getJson('/api/transactions');
      setState(() => _tx = (res.data as List<dynamic>?) ?? []);
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          OutlinedButton(onPressed: _load, child: const Text('Refresh')),
        ]),
        const SizedBox(height: 16),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: ListView.separated(
            itemCount: _tx.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final t = _tx[i] as Map<String, dynamic>;
              return ListTile(
                title: Text('Txn ${t['id']} - ${t['type'] ?? ''}'),
                subtitle: Text('Acc: ${t['accountNumber']} Amount: ${t['amount']} Time: ${t['timestamp']}'),
              );
            },
          ),
        ),
      ]),
    );
  }
}
