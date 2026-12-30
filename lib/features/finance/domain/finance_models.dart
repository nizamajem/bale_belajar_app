const expenseCategories = [
  'Makanan',
  'Transportasi',
  'Belanja',
  'Tagihan',
  'Pendidikan',
  'Hiburan',
  'Kesehatan',
  'Sedekah',
  'Lainnya',
];
const incomeCategories = ['Uang saku', 'Gaji', 'Usaha', 'Hadiah', 'Lainnya'];
const financeWallets = ['Tunai', 'Bank', 'E-wallet'];

String rupiah(int amount) {
  final digits = amount.abs().toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return '${amount < 0 ? '-' : ''}Rp $digits';
}

class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.wallet,
    required this.date,
    this.note = '',
  });

  final String id;

  /// Whole rupiah, stored as integers to avoid floating point rounding.
  final int amount;
  final bool isIncome;
  final String category;
  final String wallet;
  final DateTime date;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'isIncome': isIncome,
    'category': category,
    'wallet': wallet,
    'date': date.toIso8601String(),
    'note': note,
  };

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'] as int;
    final isIncome = json['isIncome'] as bool;
    final category = json['category'] as String;
    final wallet = json['wallet'] as String;
    if (amount <= 0 ||
        amount > 999999999999 ||
        !(isIncome ? incomeCategories : expenseCategories).contains(category) ||
        !financeWallets.contains(wallet)) {
      throw const FormatException('Transaksi tidak valid.');
    }
    return FinanceTransaction(
      id: json['id'] as String,
      amount: amount,
      isIncome: isIncome,
      category: category,
      wallet: wallet,
      date: DateTime.parse(json['date'] as String),
      note: json['note'] as String? ?? '',
    );
  }
}

class FinanceSummary {
  FinanceSummary(
    List<FinanceTransaction> transactions,
    DateTime period, {
    bool yearly = false,
    String? wallet,
  }) {
    final scoped = transactions.where(
      (t) => wallet == null || t.wallet == wallet,
    );
    balance = scoped.fold(
      0,
      (sum, t) => sum + (t.isIncome ? t.amount : -t.amount),
    );
    entries =
        scoped
            .where(
              (t) =>
                  t.date.year == period.year &&
                  (yearly || t.date.month == period.month),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    income = entries
        .where((t) => t.isIncome)
        .fold(0, (sum, t) => sum + t.amount);
    expense = entries
        .where((t) => !t.isIncome)
        .fold(0, (sum, t) => sum + t.amount);
  }
  late final int balance;
  late final int income;
  late final int expense;
  late final List<FinanceTransaction> entries;

  Map<String, int> categories(bool isIncome) {
    final totals = <String, int>{};
    for (final t in entries.where((t) => t.isIncome == isIncome)) {
      totals.update(t.category, (v) => v + t.amount, ifAbsent: () => t.amount);
    }
    return Map.fromEntries(
      totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}
