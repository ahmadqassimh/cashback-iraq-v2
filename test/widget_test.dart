import 'package:cashback_iq/app/theme.dart';
import 'package:cashback_iq/core/env.dart';
import 'package:cashback_iq/core/format.dart';
import 'package:cashback_iq/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('تنسيق الأرقام', () {
    test('المبالغ تُنسّق بالدينار', () {
      expect(Fmt.money(25000), '25,000 د.ع');
      expect(Fmt.money(null), '0 د.ع');
    });

    test('النسب تُنسّق', () {
      expect(Fmt.percent(5), '5%');
      expect(Fmt.percent(2.5), '2.5%');
    });

    test('الأحرف الأولى من الاسم', () {
      expect(Fmt.initials('أحمد قاسم'), 'أق');
      expect(Fmt.initials(''), '؟');
    });
  });

  group('توحيد رقم الهاتف', () {
    test('يقبل الصيغ العراقية المختلفة', () {
      expect(Env.normalizePhone('07701234567'), '07701234567');
      expect(Env.normalizePhone('+9647701234567'), '07701234567');
      expect(Env.normalizePhone('009647701234567'), '07701234567');
      expect(Env.normalizePhone('7701234567'), '07701234567');
    });

    test('يرفض الأرقام غير الصحيحة', () {
      expect(Env.isValidPhone('12345'), isFalse);
      expect(Env.isValidPhone('0770123456'), isFalse);
      expect(Env.isValidPhone('07701234567'), isTrue);
    });

    test('يبني البريد الداخلي من الهاتف', () {
      expect(Env.emailForPhone('07701234567'), 'p07701234567@cashbackiq.app');
    });
  });

  group('نماذج البيانات', () {
    test('الفاتورة تُقرأ من الخريطة', () {
      final inv = Invoice.fromMap({
        'id': 'a1',
        'customer_id': 'c1',
        'store_id': 's1',
        'status': 'approved',
        'amount': 50000,
        'cashback_percent': 5,
        'cashback_amount': 2500,
      });
      expect(inv.amount, 50000);
      expect(inv.cashbackAmount, 2500);
      expect(inv.statusLabel, 'مقبولة');
    });

    test('المحفظة تُقرأ من الخريطة', () {
      final w = Wallet.fromMap({'available_balance': 12000, 'pending_balance': 3000});
      expect(w.availableBalance, 12000);
      expect(w.pendingBalance, 3000);
    });

    test('المتجر يُقرأ مع القيم الافتراضية', () {
      final s = Store.fromMap({'id': 's1', 'name': 'متجر تجريبي'});
      expect(s.name, 'متجر تجريبي');
      expect(s.cashbackPercent, 0);
      expect(s.isActive, isTrue);
    });
  });

  group('الثيم', () {
    testWidgets('الثيم الفاتح والداكن يُبنيان', (tester) async {
      expect(AppTheme.light().brightness, Brightness.light);
      expect(AppTheme.dark().brightness, Brightness.dark);
    });

    testWidgets('زر يعمل ويُعرض بالعربية', (tester) async {
      var tapped = false;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => tapped = true,
                child: const Text('رفع فاتورة'),
              ),
            ),
          ),
        ),
      ));
      expect(find.text('رفع فاتورة'), findsOneWidget);
      await tester.tap(find.text('رفع فاتورة'));
      expect(tapped, isTrue);
    });
  });
}
