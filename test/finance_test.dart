import 'package:bale_belajar_app/features/finance/data/finance_repository.dart';
import 'package:bale_belajar_app/features/finance/domain/finance_models.dart';
import 'package:bale_belajar_app/features/finance/presentation/finance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

FinanceTransaction transaction(
  String id,
  int amount,
  bool income,
  DateTime date, {
  String wallet = 'Tunai',
}) => FinanceTransaction(
  id: id,
  amount: amount,
  isIncome: income,
  category: income ? 'Gaji' : 'Makanan',
  wallet: wallet,
  date: date,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('monthly, yearly and wallet filters preserve all-time balance', () {
    final entries = [
      transaction('1', 1000000, true, DateTime(2026, 1, 1)),
      transaction('2', 25000, false, DateTime(2026, 12, 30)),
      transaction('3', 10000, false, DateTime(2025, 12, 1)),
      transaction('4', 20000, false, DateTime(2026, 12, 31), wallet: 'Bank'),
    ];
    final monthly = FinanceSummary(entries, DateTime(2026, 12));
    expect(monthly.balance, 945000);
    expect(monthly.expense, 45000);
    expect(monthly.income, 0);
    expect(monthly.categories(false), {'Makanan': 45000});
    expect(
      FinanceSummary(entries, DateTime(2026), yearly: true).income,
      1000000,
    );
    expect(
      FinanceSummary(entries, DateTime(2026, 12), wallet: 'Tunai').expense,
      25000,
    );
    expect(monthly.entries.first.id, '4');
    expect(rupiah(-1250000), '-Rp 1.250.000');
  });

  test(
    'ledger persists edits and deletion and stays isolated per account',
    () async {
      final first = FinanceRepository('account/a');
      final second = FinanceRepository('account/b');
      await first.save([
        transaction('1', 50000, false, DateTime(2026, 12, 30)),
      ]);
      expect(
        (await FinanceRepository('account/a').load()).single.amount,
        50000,
      );
      expect(await second.load(), isEmpty);
      await first.save([
        transaction('1', 75000, false, DateTime(2026, 12, 30)),
      ]);
      expect((await first.load()).single.amount, 75000);
      await first.save([]);
      expect(await first.load(), isEmpty);
    },
  );

  test(
    'corrupt storage surfaces an error without overwriting existing data',
    () async {
      SharedPreferences.setMockInitialValues({
        'bale_finance_v1_a': 'broken-json',
      });
      await expectLater(FinanceRepository('a').load(), throwsFormatException);
      expect(
        (await SharedPreferences.getInstance()).getString('bale_finance_v1_a'),
        'broken-json',
      );
    },
  );

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      'transaction form validates and saves on a small screen at $scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const FinanceScreen(accountId: 'test'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Catat transaksi'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Simpan transaksi'));
        await tester.tap(find.text('Simpan transaksi'));
        await tester.pumpAndSettle();
        expect(find.text('Masukkan nominal lebih dari 0.'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).first, '25000');
        await tester.ensureVisible(find.text('Simpan transaksi'));
        await tester.tap(find.text('Simpan transaksi'));
        await tester.pumpAndSettle();
        expect((await FinanceRepository('test').load()).single.amount, 25000);
      },
    );
  }
}
