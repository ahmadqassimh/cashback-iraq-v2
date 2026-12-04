# كاش باك العراق — Cashback IQ

تطبيق استرداد الكاش باك للمتاجر العراقية، مبني بـ Flutter + Supabase.

## التشغيل

```bash
flutter pub get
flutter run -d chrome
```

## البنية

- `lib/app` — الثيم، التوجيه، الحالة العامة، الهيكل
- `lib/core` — الإعدادات، التنسيق، الأخطاء، المكوّنات المشتركة
- `lib/data` — النماذج، المصادقة، طبقة الـAPI
- `lib/features` — شاشات العميل، التاجر، الإدارة

## الاختبارات

```bash
flutter analyze
flutter test
```
