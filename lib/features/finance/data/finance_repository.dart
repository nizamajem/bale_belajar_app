import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/finance_models.dart';

/// Local ledger, isolated by account. No demo transactions or remote sync.
class FinanceRepository {
  FinanceRepository(String accountId)
    : _key = 'bale_finance_v1_${Uri.encodeComponent(accountId)}';
  final String _key;

  Future<List<FinanceTransaction>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map(
          (row) => FinanceTransaction.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }

  Future<void> save(List<FinanceTransaction> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      _key,
      jsonEncode(entries.map((t) => t.toJson()).toList()),
    );
    if (!saved) throw StateError('Catatan belum berhasil disimpan.');
  }
}
