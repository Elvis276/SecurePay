import 'package:flutter/material.dart';
import 'package:securepay/widgets/app_navigation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HistoryPageWidget extends StatefulWidget {
  const HistoryPageWidget({super.key});

  static String routeName = 'Historypage';
  static String routePath = '/historypage';

  @override
  State<HistoryPageWidget> createState() => _HistoryPageWidgetState();
}

class _HistoryPageWidgetState extends State<HistoryPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  bool showAll = false;
  String searchQuery = "";
  List<Map<String, dynamic>> transactions = [];
  bool _isLoading = true;

  RealtimeChannel? _channel; // for Supabase realtime subscription

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _subscribeToRealtime(); // subscribe to realtime changes
  }

  @override
  void dispose() {
    _channel?.unsubscribe(); // cleanup subscription when widget is destroyed
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final response = await supabase
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .order('date_time', ascending: false);

      setState(() {
        transactions = List<Map<String, dynamic>>.from(response);
      });
    } catch (e) {
      print("Error loading transactions: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) return;

    _channel = supabase.channel('transactions-channel')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'transactions',
        callback: (payload) {
          final newRow = payload.newRecord;
          if (newRow['user_id'] == user.id) {
            // only update if this user's transactions change
            _loadTransactions();
          }
        },
      )
      ..subscribe();
  }

  String _formatDateTime(dynamic dateTimeValue) {
    if (dateTimeValue == null) return "N/A";
    try {
      final dt = DateTime.parse(dateTimeValue.toString()).toLocal();
      return "${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (e) {
      return "N/A";
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredTransactions = transactions.where((tx) {
      final merchant = (tx["merchant"] ?? "").toString().toLowerCase();
      final method = (tx["payment_method"] ?? "").toString().toLowerCase();
      return merchant.contains(searchQuery.toLowerCase()) ||
          method.contains(searchQuery.toLowerCase());
    }).toList();

    final displayedTransactions =
    showAll ? filteredTransactions : filteredTransactions.take(3).toList();

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const CustomAppBar(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 30),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    color: Color(0xFF091A71),
                    size: 28,
                  ),
                  SizedBox(width: 16),
                  Text(
                    'Transaction History',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search transactions',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                  const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : (displayedTransactions.isEmpty
                  ? const Center(
                child: Text(
                  "No transactions found.",
                  style: TextStyle(color: Colors.black54),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: displayedTransactions.length,
                itemBuilder: (context, index) {
                  final tx = displayedTransactions[index];
                  return _buildTransactionCard(
                    date: _formatDateTime(tx["date_time"]),
                    merchant: tx["merchant"] ?? "Unknown",
                    status: tx["status"] ?? "Pending",
                    method: tx["payment_method"] ?? "N/A",
                    amount: tx["amount"]?.toString() ?? "0.00",
                  );
                },
              )),
            ),
            if (!showAll && filteredTransactions.length > 3)
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Center(
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        showAll = true;
                      });
                    },
                    child: const Text(
                      "Show All Transactions",
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF091A71),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionCard({
    required String date,
    required String merchant,
    required String status,
    required String method,
    required String amount,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [
          BoxShadow(
            blurRadius: 8,
            color: Color(0x1A000000),
            offset: Offset(0.0, 2),
          )
        ],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4CAF50),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              merchant,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  method,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  amount,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF44336),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
