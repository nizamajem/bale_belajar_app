import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/finance_repository.dart';
import '../domain/finance_models.dart';

const _blue = Color(0xFF1767C3);
const _ink = Color(0xFF172B4D);
const _muted = Color(0xFF6B778C);
const _colors = [
  Color(0xFFFF7A18),
  Color(0xFFF0B900),
  Color(0xFFFF688A),
  Color(0xFF2867E8),
  Color(0xFF7E65D8),
  Color(0xFF12B886),
  Color(0xFF6B8199),
  Color(0xFFEE4E5A),
  Color(0xFF36B8CE),
];
const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({required this.accountId, super.key});
  final String accountId;
  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  late final _repository = FinanceRepository(widget.accountId);
  List<FinanceTransaction> _transactions = [];
  DateTime _period = DateTime(DateTime.now().year, DateTime.now().month);
  bool _yearly = false;
  bool _incomeReport = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _wallet;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await _repository.load();
      if (mounted) setState(() => _transactions = entries);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Catatan belum bisa dibaca. Coba muat ulang.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _persist(List<FinanceTransaction> next) async {
    setState(() => _saving = true);
    try {
      await _repository.save(next);
      if (!mounted) return false;
      setState(() => _transactions = next);
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Gagal menyimpan. Catatan sebelumnya tetap tersedia.',
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit([FinanceTransaction? entry]) async {
    final result = await showModalBottomSheet<FinanceTransaction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (_) => _TransactionForm(entry: entry),
    );
    if (result == null || !mounted) return;
    final saved = await _persist([
      ..._transactions.where((t) => t.id != result.id),
      result,
    ]);
    if (saved && mounted) {
      setState(() {
        _period = DateTime(result.date.year, result.date.month);
        _wallet = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            entry == null
                ? 'Transaksi berhasil dicatat.'
                : 'Transaksi diperbarui.',
          ),
        ),
      );
    }
  }

  Future<void> _delete(FinanceTransaction entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
          '${entry.category} sebesar ${rupiah(entry.amount)} akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _persist(_transactions.where((t) => t.id != entry.id).toList());
    }
  }

  void _movePeriod(int direction) => setState(() {
    _period = _yearly
        ? DateTime(_period.year + direction, _period.month)
        : DateTime(_period.year, _period.month + direction);
  });

  @override
  Widget build(BuildContext context) {
    final summary = FinanceSummary(
      _transactions,
      _period,
      yearly: _yearly,
      wallet: _wallet,
    );
    final totals = summary.categories(_incomeReport);
    final total = _incomeReport ? summary.income : summary.expense;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      floatingActionButton: _loading || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: _saving ? null : () => _edit(),
              backgroundColor: _blue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Catat transaksi'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Muat ulang'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  Container(
                    color: _blue,
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              color: Colors.white,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Keuangan',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Kenali pengeluaran, bangun kebiasaan baik.',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Saldo seluruh waktu',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                            DropdownButton<String>(
                              value: _wallet ?? 'Semua dompet',
                              dropdownColor: _blue,
                              underline: const SizedBox(),
                              iconEnabledColor: Colors.white,
                              style: const TextStyle(color: Colors.white),
                              items: ['Semua dompet', ...financeWallets]
                                  .map(
                                    (w) => DropdownMenuItem(
                                      value: w,
                                      child: Text(w),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (w) => setState(
                                () => _wallet = w == 'Semua dompet' ? null : w,
                              ),
                            ),
                          ],
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            rupiah(summary.balance),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Periode sebelumnya',
                                  onPressed: () => _movePeriod(-1),
                                  icon: const Icon(Icons.chevron_left),
                                ),
                                Expanded(
                                  child: Text(
                                    _yearly
                                        ? '${_period.year}'
                                        : '${_months[_period.month - 1]} ${_period.year}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _ink,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Periode berikutnya',
                                  onPressed: () => _movePeriod(1),
                                  icon: const Icon(Icons.chevron_right),
                                ),
                              ],
                            ),
                            Center(
                              child: SegmentedButton<bool>(
                                showSelectedIcon: false,
                                style: const ButtonStyle(
                                  padding: WidgetStatePropertyAll(
                                    EdgeInsets.symmetric(horizontal: 8),
                                  ),
                                ),
                                segments: const [
                                  ButtonSegment(
                                    value: false,
                                    label: Text('Bulanan'),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    label: Text('Tahunan'),
                                  ),
                                ],
                                selected: {_yearly},
                                onSelectionChanged: (v) =>
                                    setState(() => _yearly = v.first),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _AmountCard(
                                  label: 'Pemasukan',
                                  amount: summary.income,
                                  color: const Color(0xFF159A72),
                                  icon: Icons.south_west,
                                ),
                                _AmountCard(
                                  label: 'Pengeluaran',
                                  amount: summary.expense,
                                  color: const Color(0xFFEA6576),
                                  icon: Icons.north_east,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            _Panel(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'Laporan keuangan',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: _ink,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SegmentedButton<bool>(
                                    showSelectedIcon: false,
                                    style: const ButtonStyle(
                                      padding: WidgetStatePropertyAll(
                                        EdgeInsets.symmetric(horizontal: 8),
                                      ),
                                    ),
                                    segments: const [
                                      ButtonSegment(
                                        value: false,
                                        label: Text('Pengeluaran'),
                                      ),
                                      ButtonSegment(
                                        value: true,
                                        label: Text('Pemasukan'),
                                      ),
                                    ],
                                    selected: {_incomeReport},
                                    onSelectionChanged: (v) =>
                                        setState(() => _incomeReport = v.first),
                                  ),
                                  const SizedBox(height: 20),
                                  if (totals.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 24,
                                      ),
                                      child: Column(
                                        children: [
                                          const Icon(
                                            Icons.donut_large_rounded,
                                            size: 56,
                                            color: Color(0xFFCFDAE8),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Belum ada ${_incomeReport ? 'pemasukan' : 'pengeluaran'} di periode ini.',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: _muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...[
                                    Center(
                                      child: SizedBox(
                                        width: 180,
                                        height: 180,
                                        child: CustomPaint(
                                          painter: _DonutPainter(
                                            totals.values.toList(),
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: const EdgeInsets.all(38),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Text(
                                                    'Total',
                                                    style: TextStyle(
                                                      color: _muted,
                                                    ),
                                                  ),
                                                  FittedBox(
                                                    child: Text(
                                                      rupiah(total),
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: _ink,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    const Text(
                                      'Rincian per kategori',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _ink,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ...totals.entries.indexed.map((item) {
                                      final (index, category) = item;
                                      final ratio = category.value / total;
                                      final count = summary.entries
                                          .where(
                                            (t) =>
                                                t.isIncome == _incomeReport &&
                                                t.category == category.key,
                                          )
                                          .length;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color:
                                                    _colors[index %
                                                        _colors.length],
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    category.key,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  LinearProgressIndicator(
                                                    value: ratio,
                                                    color:
                                                        _colors[index %
                                                            _colors.length],
                                                    backgroundColor:
                                                        const Color(0xFFEDF0F5),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                    minHeight: 4,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    rupiah(category.value),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  Text(
                                                    '$count transaksi · ${(ratio * 100).toStringAsFixed(1)}%',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: _muted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Riwayat transaksi',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: _ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${summary.entries.length} catatan',
                                  style: const TextStyle(color: _muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (summary.entries.isEmpty)
                              const _Panel(
                                child: Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 40,
                                        color: _muted,
                                      ),
                                      SizedBox(height: 10),
                                      Text(
                                        'Mulai dari transaksi pertamamu',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Catat uang masuk atau belanja harian lewat tombol di bawah.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: _muted),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ...summary.entries.map(
                                (t) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _Panel(
                                    child: InkWell(
                                      onTap: _saving ? null : () => _edit(t),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: t.isIncome
                                                ? const Color(0xFFE5F7EF)
                                                : const Color(0xFFFFEFF1),
                                            child: Icon(
                                              t.isIncome
                                                  ? Icons.south_west
                                                  : Icons.north_east,
                                              color: t.isIncome
                                                  ? Colors.teal
                                                  : Colors.redAccent,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  t.category,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                Text(
                                                  '${t.date.day} ${_months[t.date.month - 1]} ${t.date.year} · ${t.wallet}',
                                                  style: const TextStyle(
                                                    color: _muted,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                if (t.note.isNotEmpty)
                                                  Text(
                                                    t.note,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: _muted,
                                                    ),
                                                  ),
                                                const SizedBox(height: 5),
                                                Text(
                                                  '${t.isIncome ? '+' : '-'}${rupiah(t.amount)}',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    color: t.isIncome
                                                        ? Colors.teal
                                                        : Colors.redAccent,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          PopupMenuButton<String>(
                                            enabled: !_saving,
                                            tooltip: 'Tindakan transaksi',
                                            onSelected: (action) {
                                              if (action == 'edit') {
                                                _edit(t);
                                              } else {
                                                _delete(t);
                                              }
                                            },
                                            itemBuilder: (_) => const [
                                              PopupMenuItem(
                                                value: 'edit',
                                                child: Text('Ubah'),
                                              ),
                                              PopupMenuItem(
                                                value: 'delete',
                                                child: Text('Hapus'),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            const Text(
                              'Tersimpan di perangkat ini, terpisah per akun. Belum tersinkron ke perangkat lain.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: _muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE7ECF3)),
    ),
    child: child,
  );
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });
  final String label;
  final int amount;
  final Color color;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minWidth: 140),
    child: _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: _muted)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rupiah(amount),
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values);
  final List<int> values;
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total == 0) return;
    var start = -math.pi / 2;
    final rect = Rect.fromLTWH(15, 15, size.width - 30, size.height - 30);
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = _colors[i % _colors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 28,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) => true;
}

class _TransactionForm extends StatefulWidget {
  const _TransactionForm({this.entry});
  final FinanceTransaction? entry;
  @override
  State<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<_TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.entry?.amount.toString() ?? '',
  );
  late final _note = TextEditingController(text: widget.entry?.note ?? '');
  late bool _income = widget.entry?.isIncome ?? false;
  late String _category = widget.entry?.category ?? expenseCategories.first;
  late String _wallet = widget.entry?.wallet ?? financeWallets.first;
  late DateTime _date = widget.entry?.date ?? DateTime.now();
  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.entry == null ? 'Catat transaksi' : 'Ubah transaksi',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              segments: const [
                ButtonSegment(value: false, label: Text('Pengeluaran')),
                ButtonSegment(value: true, label: Text('Pemasukan')),
              ],
              selected: {_income},
              onSelectionChanged: (v) => setState(() {
                _income = v.first;
                _category =
                    (_income ? incomeCategories : expenseCategories).first;
              }),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(12),
              ],
              decoration: const InputDecoration(
                labelText: 'Nominal',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                  ? 'Masukkan nominal lebih dari 0.'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _category,
              key: ValueKey(_income),
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: (_income ? incomeCategories : expenseCategories)
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _wallet,
              decoration: const InputDecoration(
                labelText: 'Dompet',
                border: OutlineInputBorder(),
              ),
              items: financeWallets
                  .map((w) => DropdownMenuItem(value: w, child: Text(w)))
                  .toList(),
              onChanged: (v) => setState(() => _wallet = v!),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined, color: _blue),
              title: const Text('Tanggal'),
              subtitle: Text(
                '${_date.day} ${_months[_date.month - 1]} ${_date.year}',
              ),
              trailing: const Icon(Icons.expand_more),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100, 12, 31),
                );
                if (date != null && mounted) setState(() => _date = date);
              },
            ),
            TextFormField(
              controller: _note,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Contoh: makan siang di kampus',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.all(16),
              ),
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  FinanceTransaction(
                    id:
                        widget.entry?.id ??
                        DateTime.now().microsecondsSinceEpoch.toString(),
                    amount: int.parse(_amount.text),
                    isIncome: _income,
                    category: _category,
                    wallet: _wallet,
                    date: _date,
                    note: _note.text.trim(),
                  ),
                );
              },
              icon: const Icon(Icons.check),
              label: const Text('Simpan transaksi'),
            ),
          ],
        ),
      ),
    ),
  );
}
