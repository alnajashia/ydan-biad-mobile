import 'package:flutter/material.dart';

import '../../../../../core/errors/error_messages.dart';
import '../../../../../core/services/reference_payload.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_header.dart';

/// «الشروط والأحكام» — the full «يد بيد» shipping terms.
///
/// Opened from the register screen's «أوافق على الشروط
/// والأحكام» row with [requireAgreement]: the large bottom
/// «أوافق على الشروط والأحكام» button does not appear until
/// the user scrolls to the end of the terms (Ahmed,
/// 2026-12-31) — the bottom-left button scrolls there — and
/// pressing it pops with `true` (the register checkbox gets
/// checked); leaving with the back button pops with `null`
/// and the checkbox stays as it was. Opened from login it is
/// read-only (no agreement button).
///
/// The text below is an original draft written for «يد بيد»
/// shipping — account/identity accuracy, admin activation,
/// shipment contents and prohibited items, pricing by weight,
/// custody/delivery codes, pickup/delivery, liability limits,
/// suspension, data privacy and changes to the terms. It is a
/// draft for the owner's review, not copied from any other
/// app's terms.
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key, this.requireAgreement = false});

  final bool requireAgreement;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  final _scroll = ScrollController();
  bool _atBottom = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Short terms that fit without scrolling count as already
    // at the end, so the agree button appears.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  List<(String, String)> get _sections => termsSectionsFor(context);

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final atBottom =
        _scroll.position.pixels >= _scroll.position.maxScrollExtent - 140;
    if (atBottom != _atBottom) setState(() => _atBottom = atBottom);
  }

  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      _scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    0,
                  ),
                  child: Column(
                    children: [
                      // Title only, no logo (Ahmed, 2026-12-30).
                      AppHeaderRow(
                        title: 'الشروط والأحكام',
                        backIcon: Icons.arrow_back_rounded,
                        titleStyle: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      // Intro only from registration; from
                      // settings/login there is no intro.
                      if (widget.requireAgreement) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'اقرأ الشروط بهدوء ووافق عليها',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Expanded(
                  child: ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.xxl,
                    ),
                    itemCount:
                        _sections.length + (widget.requireAgreement ? 0 : 1),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      if (!widget.requireAgreement &&
                          index == _sections.length) {
                        // Orange close at the very end of the
                        // scroll (settings/login context).
                        return AppButton(
                          label: 'إغلاق',
                          height: 56,
                          onPressed: () => Navigator.of(context).pop(),
                        );
                      }
                      final section = _sections[index];
                      return TermsSectionCard(
                        number: index + 1,
                        title: section.$1,
                        body: section.$2,
                      );
                    },
                  ),
                ),
                if (widget.requireAgreement && _atBottom)
                  Container(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      AppSpacing.md,
                      AppSpacing.page,
                      AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(
                        top: BorderSide(color: theme.dividerColor),
                      ),
                    ),
                    child: AppButton(
                      label: 'أوافق على الشروط والأحكام',
                      height: 56,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
              ],
            ),
            // Floating scroll-to-bottom shortcut, bottom-left as
            // in the reference design (physical left, even in
            // RTL). It hides once the end of the terms is
            // reached — which is when the agree button appears.
            if (!_atBottom)
              Positioned(
                left: AppSpacing.lg,
                bottom: AppSpacing.xxl,
                child: FloatingActionButton.small(
                  heroTag: 'terms-scroll-to-bottom',
                  tooltip: 'الانتقال إلى نهاية الشروط',
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.white,
                  onPressed: _scrollToBottom,
                  child: const Icon(Icons.keyboard_double_arrow_down_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The terms sections to show: from the unified reference
/// payload when the backend carries them (cached offline),
/// otherwise the built-in draft sections below. Shared by the
/// terms screen and the post-login terms popup, so both show
/// exactly the same text.
List<(String, String)> termsSectionsFor(BuildContext context) {
  final terms = ReferenceStore.current.terms(
    Localizations.localeOf(context).languageCode,
  );
  if (terms.trim().isEmpty) return _termsSections;
  return [('الشروط والأحكام', ErrorMessages.plainWording(terms))];
}

/// One numbered terms section card (terms screen + popup).
class TermsSectionCard extends StatelessWidget {
  const TermsSectionCard({
    super.key,
    required this.number,
    required this.title,
    required this.body,
  });

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(body, style: theme.textTheme.bodyLarge?.copyWith(height: 1.7)),
        ],
      ),
    );
  }
}

/// The terms draft: (heading, body) per section, in order.
const List<(String, String)> _termsSections = [
  (
    'قبول الشروط ونطاق الخدمة',
    '«يد بيد» خدمة شحن وتوصيل طرود بين المدن والمديريات عبر فروع '
        'ومندوبين وسائقين معتمدين. إنشاء الحساب أو طلب أي شحنة يعني '
        'قبولك لهذه الشروط كاملة. إذا لم توافق عليها، فلا تنشئ حساباً '
        'ولا تستخدم الخدمة.',
  ),
  (
    'إنشاء الحساب وصحة البيانات والهوية',
    'أنت مسؤول عن جميع المعلومات التي تقوم بإدخالها، ويجب أن تكون '
        'صحيحة وكاملة ومطابقة لبطاقتك الشخصية: الاسم الكامل كما هو '
        'مدوّن في البطاقة، ورقم هاتف تملكه وتستطيع استقبال الرسائل '
        'والمكالمات عليه، وصورة هوية واضحة وصحيحة. في حالة تم إدخال '
        'موقع خاطئ يتحمل المستخدم المسؤولية ويقوم بدفع غرامة مقابل '
        'ذلك أو يتم حظر حسابه وذلك حسب الوضع. لا يجوز إنشاء حساب '
        'ببيانات شخص آخر أو انتحال صفة غيرك، وحسابك شخصي لا يجوز '
        'مشاركة كلمة مروره مع أي شخص.',
  ),
  (
    'تفعيل الحساب من الإدارة',
    'بعد التسجيل والتحقق من رقم هاتفك يبقى حسابك بانتظار مراجعة '
        'الإدارة وتفعيله، ولا تستطيع طلب الشحنات قبل التفعيل. يحق '
        'للإدارة طلب استكمال أو تصحيح أي بيانات أو مستندات، ورفض '
        'تفعيل أي حساب بياناته ناقصة أو غير صحيحة أو لا تطابق الهوية '
        'المرفقة، دون أن يترتب على ذلك أي التزام تجاهك.',
  ),
  (
    'إنشاء الشحنة وبيانات المرسل والمستلم',
    'عند إنشاء شحنة يجب إدخال بيانات صحيحة للمرسل والمستلم: الاسم '
        'كما في البطاقة، ورقم هاتف فعّال، والمدينة والمديرية والعنوان '
        'بدقة، واختيار فرع التسليم الذي سيستلم منه المستلم أو يُسلَّم '
        'إليه. أي خطأ في هذه البيانات قد يؤخر الشحنة أو يمنع تسليمها، '
        'وتتحمل وحدك نتيجة هذا الخطأ وما يترتب عليه من تكاليف إعادة '
        'أو تخزين.',
  ),
  (
    'محتويات الشحنة والمواد الممنوعة',
    'يجب التصريح بصدق عن محتويات كل طرد ونوعه وعدد القطع. يُمنع '
        'شحن المواد الخطرة أو القابلة للاشتعال أو الانفجار، والأسلحة '
        'والذخائر، والمخدرات وكل ما يخالف القانون، والمواد سريعة '
        'التلف دون تصريح واتفاق مسبق، والنقود والمجوهرات والأشياء '
        'الثمينة دون تصريح صريح وقبول من الإدارة. يحق للفرع أو '
        'المندوب رفض استلام أي طرد مشتبه بمحتوياته أو طلب فتحه '
        'للمعاينة بحضورك، وتتحمل المسؤولية القانونية الكاملة عن أي '
        'محتويات ممنوعة أو غير مصرّح بها.',
  ),
  (
    'الوزن والتسعير والدفع',
    'تُحسب أجرة الشحن بحسب الوزن الفعلي للطرد كما يُوزن عند '
        'الاستلام من المندوب أو الفرع، وبحسب مسار الشحنة بين مدينة '
        'الإرسال ومدينة التسليم أو أجرة النقل داخل المدينة نفسها، '
        'وفق أسعار الخدمة المعلنة وقت إنشاء الشحنة. إذا اختلف الوزن '
        'الفعلي عما أدخلته، يُعتمد الوزن الفعلي ويُعدَّل السعر '
        'بناءً عليه. تُدفع الأجرة بالطريقة المتفق عليها عند إنشاء '
        'الشحنة أو عند التسليم بحسب ما يظهر لك في التطبيق، ولا '
        'تُسلَّم الشحنة قبل سداد المستحق عليها.',
  ),
  (
    'الاستلام والتسليم والمواعيد',
    'يجب أن يكون الشخص الموجود عند استلام الطرد منك أو عند '
        'تسليمه للمستلم بنفس الاسم المدوّن في البطاقة، وأن يبرز '
        'بطاقته عند الطلب. مواعيد الاستلام والتسليم تقديرية وقد '
        'تتأثر بظروف الطريق والطقس والازدحام وغيرها من الظروف '
        'الخارجة عن إرادتنا، وسنبذل جهدنا لإبلاغك بأي تأخير مهم. '
        'إذا تعذّر التسليم لعدم الرد أو خطأ العنوان أو غياب المستلم، '
        'تُحفظ الشحنة في فرع التسليم مدة معقولة ثم قد تُعاد إلى '
        'المرسل على نفقته.',
  ),
  (
    'رموز الاستلام والتسليم ومسؤوليتها',
    'لكل شحنة رموز تحقق تُستخدم لإثبات الاستلام والتسليم، وهي '
        'بمثابة توقيعك على إتمام العملية. حافظ على سرية هذه الرموز '
        'ولا تشاركها إلا مع الشخص المخوّل فعلياً بالاستلام أو '
        'التسليم؛ فمن يقدّم الرمز الصحيح يُعدّ مخوّلاً منك، ولا '
        'نتحمل مسؤولية تسليم تم بالرمز الصحيح بعد مشاركتك له. '
        'رموز الشحنة صالحة حتى تُستخدم مرة واحدة، أما رموز التحقق '
        'من رقم الهاتف وكلمة المرور فتنتهي صلاحيتها بعد مدة قصيرة '
        'من إرسالها.',
  ),
  (
    'التغليف وحماية الطرد',
    'أنت مسؤول عن تغليف طردك تغليفاً مناسباً لطبيعة محتوياته '
        'يحميه أثناء النقل والمناولة، وعن التصريح بالأشياء القابلة '
        'للكسر أو الحساسة. لا نتحمل مسؤولية تلف ناتج عن تغليف غير '
        'كافٍ أو عن طبيعة المحتويات نفسها كالسوائل المتسربة أو '
        'المواد القابلة للتلف.',
  ),
  (
    'حدود المسؤولية والتعويض',
    'نلتزم بالعناية بشحنتك من لحظة استلامها الموثّقة حتى تسليمها '
        'الموثّق بالرمز. في حال فقدان الشحنة أو تلفها بخطأ ثابت منا، '
        'يكون التعويض في حدود القيمة المصرّح بها عند إنشاء الشحنة '
        'والمثبتة بمستندات، وبما لا يتجاوز حدود التعويض المعتمدة في '
        'الخدمة. لا يشمل التعويض المحتويات الممنوعة أو غير '
        'المصرّح بها أو غير المثبتة القيمة، ولا الخسائر غير '
        'المباشرة كفوات الربح أو تأخر المناسبات، ولا الأضرار '
        'الناتجة عن قوة قاهرة أو ظروف أمنية أو طبيعية خارجة عن '
        'إرادتنا. يجب الإبلاغ عن أي فقدان أو تلف فور الاستلام أو '
        'عند اكتشافه مباشرة مع إرفاق ما يثبته.',
  ),
  (
    'إلغاء الشحنة أو تعديلها',
    'يمكنك تعديل بيانات شحنتك أو إلغاؤها ما دامت الشحنة '
        'عند المرسل ولم يستلمها المندوب أو الفرع بعد. بعد الاستلام '
        'الفعلي لا يمكن الإلغاء أو التعديل من التطبيق، وتواصل مع '
        'الفرع أو الدعم لبحث الممكن، وقد تترتب أجور نقل أو إعادة '
        'بحسب المرحلة التي وصلتها الشحنة.',
  ),
  (
    'إيقاف الحساب أو حظره',
    'يحق للإدارة إيقاف حسابك مؤقتاً أو حظره نهائياً عند إدخال '
        'بيانات أو مواقع خاطئة، أو شحن مواد ممنوعة، أو إساءة استخدام '
        'الخدمة أو المندوبين والموظفين، أو محاولة التحايل على '
        'الأجور أو الرموز، أو مخالفة أي بند من هذه الشروط. الإيقاف '
        'لا يعفيك من سداد أي مستحقات قائمة، وتبقى الشحنات الجارية '
        'خاضعة لمعالجة الإدارة بما يحفظ حقوق جميع الأطراف.',
  ),
  (
    'خصوصية بياناتك',
    'نستخدم بياناتك وصورة هويتك فقط لتشغيل الخدمة: التحقق من '
        'الحساب، واستلام الشحنات وتسليمها، والتواصل معك بشأنها. '
        'تُشارك البيانات الضرورية فقط مع الفرع والمندوب والسائق '
        'المعنيين بشحنتك، ولا نبيع بياناتك لأي جهة. احرص على حماية '
        'هاتفك وكلمة مرورك، وأبلغنا فوراً عند فقدان الهاتف أو '
        'الاشتباه باستخدام حسابك من غيرك.',
  ),
  (
    'تعديل هذه الشروط',
    'قد نحدّث هذه الشروط عند تطوير الخدمة أو تغيّر الأسعار أو '
        'المتطلبات القانونية، وسيظهر التحديث في التطبيق. استمرارك '
        'في استخدام الخدمة بعد نشر التحديث يعني قبولك له، وإذا لم '
        'توافق على أي تعديل فيمكنك التوقف عن استخدام الخدمة وإغلاق '
        'حسابك بعد تسوية الشحنات والمستحقات القائمة.',
  ),
  (
    'التواصل والشكاوى',
    'لأي استفسار أو شكوى عن شحنة، تواصل مع فرع الإرسال أو فرع '
        'التسليم أو عبر وسائل التواصل المعلنة في التطبيق، مع ذكر '
        'رمز الشحنة وبياناتها لتسريع المعالجة. سنراجع شكواك ونرد '
        'عليك في أقرب وقت ممكن.',
  ),
];
