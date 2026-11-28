# ydan_biad

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## البنية (Core) — مخصصة لباك إند Laravel `ydan-biad`

أُعيد بناء `lib/core` بالكامل ليتطابق مع عقد الـ API في مستودع
`alnajashia/ydan-biad` (routes/api.php, main @ 04db890):

- **الشبكة** (`core/network`): عميل Dio مع اعتراض توكن Sanctum،
  واعتراض تجديد تلقائي عند 401 عبر `POST /auth/refresh`
  (التوكنات تدور — يُحفظ الزوج الجديد دائماً)، وتحليل لصيغ Laravel:
  ردود المصادقة المسطّحة `{user, access_token, refresh_token, token_type, expires_in}`،
  وترقيم الصفحات `{data, meta{...}}`، وأخطاء `{message, errors{field:[...]}}`.
- **الثوابت** (`core/constants`): نقاط النهاية، ومفاتيح JSON كما هي في
  الـ Requests/Resources، ومرايا enums الباك إند
  (Gender / IdentityType / UserRole / UserStatus) بقيمها الحرفية.
- **التحقق** (`core/utils/app_validators.dart`): قواعد الباك إند نفسها —
  هاتف يمني `^7\d{8}$` بعد التطبيع (+967 / 0)، كلمة مرور 8+ مع التأكيد،
  صور هوية (png/jpg/webp، حتى 5MB).
- ملاحظة عقد: التسجيل يرجع `201 {user, message}` **بدون توكن** —
  الحساب الجديد يبدأ `suspended` بانتظار التفعيل.

### الثيم
ألوان العلامة من التصميم المعتمد: برتقالي `#FD5C01` وفيروزي `#21C7B1`،
خط **Almarai** (300/400/700/800)، نظام مسافات 4pt وأنصاف أقطار موحّدة —
فاتح وداكن كاملان في `core/theme`، وميزة `features/theme` تدير الوضع
فقط (تلقائي/فاتح/داكن). ألوان مسطّحة فقط، بلا تدرّجات.

### التشغيل ضد الباك إند المحلي
```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api   # محاكي أندرويد
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api  # جهاز حقيقي (IP الشبكة)
```
