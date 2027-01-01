import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'يد بيد'**
  String get appName;

  /// No description provided for @loginTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginTitle;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get phoneLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @loginButton.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get loginButton;

  /// No description provided for @noAccount.
  ///
  /// In ar, this message translates to:
  /// **'ليس لديك حساب؟'**
  String get noAccount;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get createAccount;

  /// No description provided for @skip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get skip;

  /// No description provided for @phoneRequired.
  ///
  /// In ar, this message translates to:
  /// **'الرقم مطلوب'**
  String get phoneRequired;

  /// No description provided for @passwordRequired.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور مطلوبة'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور قصيرة — ٨ أحرف على الأقل'**
  String get passwordTooShort;

  /// No description provided for @invalidPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف غير صحيح'**
  String get invalidPhone;

  /// No description provided for @registerTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get registerTitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get fullNameLabel;

  /// No description provided for @nameRequired.
  ///
  /// In ar, this message translates to:
  /// **'الاسم مطلوب'**
  String get nameRequired;

  /// No description provided for @genderMale.
  ///
  /// In ar, this message translates to:
  /// **'ذكر'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In ar, this message translates to:
  /// **'أنثى'**
  String get genderFemale;

  /// No description provided for @genderRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر الجنس'**
  String get genderRequired;

  /// No description provided for @agreeTermsPrefix.
  ///
  /// In ar, this message translates to:
  /// **'أوافق على'**
  String get agreeTermsPrefix;

  /// No description provided for @termsWord.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get termsWord;

  /// No description provided for @termsRequired.
  ///
  /// In ar, this message translates to:
  /// **'يجب الموافقة على الشروط'**
  String get termsRequired;

  /// No description provided for @next.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get next;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @verifyTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحقق'**
  String get verifyTitle;

  /// No description provided for @verifyCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get verifyCodeLabel;

  /// No description provided for @codeRequired.
  ///
  /// In ar, this message translates to:
  /// **'الرجاء إدخال كود التحقق'**
  String get codeRequired;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @verifySuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد رقمك بنجاح'**
  String get verifySuccessTitle;

  /// No description provided for @identityTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحقق من الهوية'**
  String get identityTitle;

  /// No description provided for @identityTypeLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع الهوية'**
  String get identityTypeLabel;

  /// No description provided for @identityNationalId.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة شخصية'**
  String get identityNationalId;

  /// No description provided for @identityPassport.
  ///
  /// In ar, this message translates to:
  /// **'جواز سفر'**
  String get identityPassport;

  /// No description provided for @identityTypeRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر نوع الهوية'**
  String get identityTypeRequired;

  /// No description provided for @identityNumberLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهوية'**
  String get identityNumberLabel;

  /// No description provided for @identityNumberRequired.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهوية مطلوب'**
  String get identityNumberRequired;

  /// No description provided for @identityExpiryLabel.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الانتهاء'**
  String get identityExpiryLabel;

  /// No description provided for @identityExpiryRequired.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الانتهاء مطلوب'**
  String get identityExpiryRequired;

  /// No description provided for @identityFrontLabel.
  ///
  /// In ar, this message translates to:
  /// **'صورة البطاقة الأمامية'**
  String get identityFrontLabel;

  /// No description provided for @identityBackLabel.
  ///
  /// In ar, this message translates to:
  /// **'صورة البطاقة الخلفية'**
  String get identityBackLabel;

  /// No description provided for @identityFrontRequired.
  ///
  /// In ar, this message translates to:
  /// **'صورة البطاقة الأمامية مطلوبة'**
  String get identityFrontRequired;

  /// No description provided for @identityBackRequired.
  ///
  /// In ar, this message translates to:
  /// **'صورة البطاقة الخلفية مطلوبة'**
  String get identityBackRequired;

  /// No description provided for @addressTitle.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get addressTitle;

  /// No description provided for @cityLabel.
  ///
  /// In ar, this message translates to:
  /// **'المدينة'**
  String get cityLabel;

  /// No description provided for @districtLabel.
  ///
  /// In ar, this message translates to:
  /// **'المديرية'**
  String get districtLabel;

  /// No description provided for @choosePlaceholder.
  ///
  /// In ar, this message translates to:
  /// **'اختر...'**
  String get choosePlaceholder;

  /// No description provided for @chooseCityFirst.
  ///
  /// In ar, this message translates to:
  /// **'اختر مدينة أولًا'**
  String get chooseCityFirst;

  /// No description provided for @cityRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر المدينة'**
  String get cityRequired;

  /// No description provided for @districtRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر المديرية'**
  String get districtRequired;

  /// No description provided for @addressLineLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان الإقامة الحالي'**
  String get addressLineLabel;

  /// No description provided for @addressLineRequired.
  ///
  /// In ar, this message translates to:
  /// **'عنوان الإقامة الحالي مطلوب'**
  String get addressLineRequired;

  /// No description provided for @createAccountButton.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب'**
  String get createAccountButton;

  /// No description provided for @submitting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الإرسال...'**
  String get submitting;

  /// No description provided for @onb1Title.
  ///
  /// In ar, this message translates to:
  /// **'شحناتك بأمان وسرعة'**
  String get onb1Title;

  /// No description provided for @onb2Title.
  ///
  /// In ar, this message translates to:
  /// **'تتبّع شحنتك لحظة بلحظة'**
  String get onb2Title;

  /// No description provided for @onb3Title.
  ///
  /// In ar, this message translates to:
  /// **'ادفع واستلم بثقة'**
  String get onb3Title;

  /// No description provided for @onbStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الآن'**
  String get onbStart;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navShipments.
  ///
  /// In ar, this message translates to:
  /// **'شحناتي'**
  String get navShipments;

  /// No description provided for @navTracking.
  ///
  /// In ar, this message translates to:
  /// **'تتبع'**
  String get navTracking;

  /// No description provided for @navAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navAccount;

  /// No description provided for @homeHeroTitle.
  ///
  /// In ar, this message translates to:
  /// **'شحناتك بأمان وسرعة'**
  String get homeHeroTitle;

  /// No description provided for @homeCreateShipment.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء شحنة جديدة'**
  String get homeCreateShipment;

  /// No description provided for @homeStatShipping.
  ///
  /// In ar, this message translates to:
  /// **'قيد الشحن'**
  String get homeStatShipping;

  /// No description provided for @homeStatAtBranch.
  ///
  /// In ar, this message translates to:
  /// **'في الفرع'**
  String get homeStatAtBranch;

  /// No description provided for @homeStatDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم'**
  String get homeStatDelivered;

  /// No description provided for @homePrices.
  ///
  /// In ar, this message translates to:
  /// **'أسعار الشحن'**
  String get homePrices;

  /// No description provided for @homeLatest.
  ///
  /// In ar, this message translates to:
  /// **'أحدث الشحنات'**
  String get homeLatest;

  /// No description provided for @ok.
  ///
  /// In ar, this message translates to:
  /// **'حسناً'**
  String get ok;

  /// No description provided for @infoExplanationTooltip.
  ///
  /// In ar, this message translates to:
  /// **'شرح'**
  String get infoExplanationTooltip;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي'**
  String get profileTitle;

  /// No description provided for @accountSettings.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات الحساب'**
  String get accountSettings;

  /// No description provided for @personalInfo.
  ///
  /// In ar, this message translates to:
  /// **'المعلومات الشخصية'**
  String get personalInfo;

  /// No description provided for @savedAddresses.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get savedAddresses;

  /// No description provided for @addAddressTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة العنوان'**
  String get addAddressTitle;

  /// No description provided for @editAddressTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل العنوان'**
  String get editAddressTitle;

  /// No description provided for @editAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editAction;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @languageArabic.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'الإنجليزية'**
  String get languageEnglish;

  /// No description provided for @appearance.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get appearance;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'النظام'**
  String get themeSystem;

  /// No description provided for @logout.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logout;

  /// No description provided for @statusLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة الحساب'**
  String get statusLabel;

  /// No description provided for @savedAddressesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد عنوان محفوظ بعد'**
  String get savedAddressesEmpty;

  /// No description provided for @statusActive.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get statusActive;

  /// No description provided for @statusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get statusSuspended;

  /// No description provided for @statusInactive.
  ///
  /// In ar, this message translates to:
  /// **'غير مفعّل'**
  String get statusInactive;

  /// No description provided for @pendingActivationTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابك قيد التفعيل'**
  String get pendingActivationTitle;

  /// No description provided for @pendingActivationBody.
  ///
  /// In ar, this message translates to:
  /// **'حسابك بانتظار تفعيل مدير النظام. يمكنك متابعة إشعاراتك وطلب تعديل بيانات حسابك وتعديل عنوانك فقط حتى يتم تفعيله.'**
  String get pendingActivationBody;

  /// No description provided for @pendingTabDisabled.
  ///
  /// In ar, this message translates to:
  /// **'هذه الصفحة غير متاحة حتى يتم تفعيل حسابك'**
  String get pendingTabDisabled;

  /// No description provided for @accountEditRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب تعديل الحساب'**
  String get accountEditRequest;

  /// No description provided for @accountEditSubmit.
  ///
  /// In ar, this message translates to:
  /// **'إرسال طلب التعديل'**
  String get accountEditSubmit;

  /// No description provided for @accountEditSubmitted.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلب تعديل الحساب، وهو قيد المراجعة'**
  String get accountEditSubmitted;

  /// No description provided for @accountEditRequestPending.
  ///
  /// In ar, this message translates to:
  /// **'لديك طلب تعديل قيد المراجعة'**
  String get accountEditRequestPending;

  /// No description provided for @accountEditRequestApproved.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة على طلب التعديل الأخير'**
  String get accountEditRequestApproved;

  /// No description provided for @accountEditRequestRejected.
  ///
  /// In ar, this message translates to:
  /// **'تم رفض طلب التعديل الأخير'**
  String get accountEditRequestRejected;

  /// No description provided for @accountEditRejectionReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الرفض'**
  String get accountEditRejectionReason;

  /// No description provided for @accountEditNoRequest.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد طلب تعديل سابق'**
  String get accountEditNoRequest;

  /// No description provided for @accountEditLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل حالة طلب التعديل'**
  String get accountEditLoadFailed;

  /// No description provided for @genderLabel.
  ///
  /// In ar, this message translates to:
  /// **'الجنس'**
  String get genderLabel;

  /// No description provided for @shipmentWord.
  ///
  /// In ar, this message translates to:
  /// **'شحنة'**
  String get shipmentWord;

  /// No description provided for @statusOnTheWay.
  ///
  /// In ar, this message translates to:
  /// **'في الطريق'**
  String get statusOnTheWay;

  /// No description provided for @wizTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب شحنة جديدة'**
  String get wizTitle;

  /// No description provided for @wizStep1.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المستلم'**
  String get wizStep1;

  /// No description provided for @wizStep2.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الشحنة'**
  String get wizStep2;

  /// No description provided for @wizStep3.
  ///
  /// In ar, this message translates to:
  /// **'الاستلام والموعد'**
  String get wizStep3;

  /// No description provided for @wizStep4.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة'**
  String get wizStep4;

  /// No description provided for @wizConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الطلب'**
  String get wizConfirm;

  /// No description provided for @wizPricesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قائمة الأسعار'**
  String get wizPricesTitle;

  /// No description provided for @wizConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد الطلب'**
  String get wizConfirmed;

  /// No description provided for @wizSavedLocation.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الموقع'**
  String get wizSavedLocation;

  /// No description provided for @altPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم آخر'**
  String get altPhone;

  /// No description provided for @altPhoneOptional.
  ///
  /// In ar, this message translates to:
  /// **'رقم آخر (اختياري)'**
  String get altPhoneOptional;

  /// No description provided for @pickupBranch.
  ///
  /// In ar, this message translates to:
  /// **'فرع التسليم'**
  String get pickupBranch;

  /// No description provided for @examplePhone.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 05xxxxxxxx'**
  String get examplePhone;

  /// No description provided for @otherParcelTypes.
  ///
  /// In ar, this message translates to:
  /// **'أنواع الطرود الأخرى'**
  String get otherParcelTypes;

  /// No description provided for @addParcel.
  ///
  /// In ar, this message translates to:
  /// **'إضافة طرد جديد'**
  String get addParcel;

  /// No description provided for @seePriceList.
  ///
  /// In ar, this message translates to:
  /// **'لمعرفة قائمة الأسعار'**
  String get seePriceList;

  /// No description provided for @removeParcel.
  ///
  /// In ar, this message translates to:
  /// **'حذف الطرد'**
  String get removeParcel;

  /// No description provided for @parcelDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيُحذف الطرد نهائياً ولا يمكن التراجع عن ذلك.'**
  String get parcelDeleteConfirmBody;

  /// No description provided for @itemsCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد العناصر'**
  String get itemsCount;

  /// No description provided for @fragile.
  ///
  /// In ar, this message translates to:
  /// **'قابل للكسر'**
  String get fragile;

  /// No description provided for @chemicals.
  ///
  /// In ar, this message translates to:
  /// **'مواد كيميائية'**
  String get chemicals;

  /// No description provided for @parcelDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف محتوى الطرد'**
  String get parcelDescription;

  /// No description provided for @parcelDescHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 3 أجهزة لابتوب'**
  String get parcelDescHint;

  /// No description provided for @ptDocuments.
  ///
  /// In ar, this message translates to:
  /// **'مستندات'**
  String get ptDocuments;

  /// No description provided for @ptParcel.
  ///
  /// In ar, this message translates to:
  /// **'طرد عام'**
  String get ptParcel;

  /// No description provided for @ptElectronics.
  ///
  /// In ar, this message translates to:
  /// **'إلكترونيات'**
  String get ptElectronics;

  /// No description provided for @ptClothes.
  ///
  /// In ar, this message translates to:
  /// **'ملابس'**
  String get ptClothes;

  /// No description provided for @ptFood.
  ///
  /// In ar, this message translates to:
  /// **'أغذية'**
  String get ptFood;

  /// No description provided for @ptMedicine.
  ///
  /// In ar, this message translates to:
  /// **'أدوية'**
  String get ptMedicine;

  /// No description provided for @ptBooks.
  ///
  /// In ar, this message translates to:
  /// **'كتب'**
  String get ptBooks;

  /// No description provided for @ptCosmetics.
  ///
  /// In ar, this message translates to:
  /// **'عناية وتجميل'**
  String get ptCosmetics;

  /// No description provided for @ptToys.
  ///
  /// In ar, this message translates to:
  /// **'ألعاب'**
  String get ptToys;

  /// No description provided for @ptFurniture.
  ///
  /// In ar, this message translates to:
  /// **'أثاث'**
  String get ptFurniture;

  /// No description provided for @ptOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get ptOther;

  /// No description provided for @pickupSection.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الاستلام'**
  String get pickupSection;

  /// No description provided for @pickupPerson.
  ///
  /// In ar, this message translates to:
  /// **'الشخص الموجود عند الاستلام'**
  String get pickupPerson;

  /// No description provided for @pickupPersonIdHint.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: يجب أن يكون الشخص الموجود عند الاستلام بنفس الاسم المدوّن في البطاقة.'**
  String get pickupPersonIdHint;

  /// No description provided for @pickupAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان بالتفصيل'**
  String get pickupAddress;

  /// No description provided for @pickupAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: سوق العاصمة'**
  String get pickupAddressHint;

  /// No description provided for @addOptional.
  ///
  /// In ar, this message translates to:
  /// **'إضافة (اختياري)'**
  String get addOptional;

  /// No description provided for @pickupDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ المطلوب للاستلام'**
  String get pickupDate;

  /// No description provided for @pmFromAddress.
  ///
  /// In ar, this message translates to:
  /// **'من العنوان'**
  String get pmFromAddress;

  /// No description provided for @pmRegistered.
  ///
  /// In ar, this message translates to:
  /// **'من عنواني المسجل'**
  String get pmRegistered;

  /// No description provided for @pmBranch.
  ///
  /// In ar, this message translates to:
  /// **'التسليم للفرع'**
  String get pmBranch;

  /// No description provided for @pmBranchDesc.
  ///
  /// In ar, this message translates to:
  /// **'سأسلم الطرد للفرع'**
  String get pmBranchDesc;

  /// No description provided for @pmRegisteredDesc.
  ///
  /// In ar, this message translates to:
  /// **'استخدام عنواني المسجل'**
  String get pmRegisteredDesc;

  /// No description provided for @mapPick.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الموقع على الخريطة'**
  String get mapPick;

  /// No description provided for @mapChange.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الموقع على الخريطة'**
  String get mapChange;

  /// No description provided for @mapPicked.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد الموقع'**
  String get mapPicked;

  /// No description provided for @mapSelectedArea.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة المحددة'**
  String get mapSelectedArea;

  /// No description provided for @mapConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الموقع'**
  String get mapConfirm;

  /// No description provided for @mapLocating.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحديد المنطقة...'**
  String get mapLocating;

  /// No description provided for @mapAreaFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر جلب اسم المنطقة — تحقق من الاتصال'**
  String get mapAreaFailed;

  /// No description provided for @revRecipient.
  ///
  /// In ar, this message translates to:
  /// **'المستلم'**
  String get revRecipient;

  /// No description provided for @revPhone.
  ///
  /// In ar, this message translates to:
  /// **'الجوال'**
  String get revPhone;

  /// No description provided for @revParcels.
  ///
  /// In ar, this message translates to:
  /// **'الطرود'**
  String get revParcels;

  /// No description provided for @revGovernorate.
  ///
  /// In ar, this message translates to:
  /// **'المحافظة'**
  String get revGovernorate;

  /// No description provided for @revDeliveryAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان التسليم'**
  String get revDeliveryAddress;

  /// No description provided for @revPickupType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الاستلام'**
  String get revPickupType;

  /// No description provided for @revAppointment.
  ///
  /// In ar, this message translates to:
  /// **'الموعد'**
  String get revAppointment;

  /// No description provided for @revSourceCity.
  ///
  /// In ar, this message translates to:
  /// **'مدينة المصدر'**
  String get revSourceCity;

  /// No description provided for @revDestinationCity.
  ///
  /// In ar, this message translates to:
  /// **'مدينة الوجهة'**
  String get revDestinationCity;

  /// No description provided for @revPriceCitiesHint.
  ///
  /// In ar, this message translates to:
  /// **'يحسب السعر بعد الوزن الفعلي من هاتين المدينتين: مدينة المصدر ومدينة الوجهة. إن لم تكن في هذا العنوان، غيّر عنوانك من «العنوان» قبل التأكيد.'**
  String get revPriceCitiesHint;

  /// No description provided for @revResponsibility.
  ///
  /// In ar, this message translates to:
  /// **'أنت مسؤول عن صحة جميع البيانات التي أدخلتها قبل تأكيد الطلب.'**
  String get revResponsibility;

  /// No description provided for @finish.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء'**
  String get finish;

  /// No description provided for @finalPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر النهائي'**
  String get finalPrice;

  /// No description provided for @senderBranch.
  ///
  /// In ar, this message translates to:
  /// **'فرع الإرسال'**
  String get senderBranch;

  /// No description provided for @senderBranchPending.
  ///
  /// In ar, this message translates to:
  /// **'لم تصل إلى فرع الإرسال بعد'**
  String get senderBranchPending;

  /// No description provided for @weightPending.
  ///
  /// In ar, this message translates to:
  /// **'لم يوزن بعد'**
  String get weightPending;

  /// No description provided for @pricePending.
  ///
  /// In ar, this message translates to:
  /// **'لم يحسب بعد'**
  String get pricePending;

  /// No description provided for @totalWeight.
  ///
  /// In ar, this message translates to:
  /// **'الوزن الإجمالي'**
  String get totalWeight;

  /// No description provided for @receivedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام الشحنة بنجاح'**
  String get receivedTitle;

  /// No description provided for @receivedFromCustomer.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام من العميل'**
  String get receivedFromCustomer;

  /// No description provided for @branchCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز تأكيد التسليم للفرع'**
  String get branchCode;

  /// No description provided for @giveCodeToBranch.
  ///
  /// In ar, this message translates to:
  /// **'اعط هذا الرمز لموظف الفرع عند تسليم الشحنة'**
  String get giveCodeToBranch;

  /// No description provided for @codeCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ الرمز'**
  String get codeCopied;

  /// No description provided for @orderStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة الطلب'**
  String get orderStatus;

  /// No description provided for @deliveredTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسليم شحنتك بنجاح'**
  String get deliveredTitle;

  /// No description provided for @verifyReceiptTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاستلام'**
  String get verifyReceiptTitle;

  /// No description provided for @verifyEnterCode.
  ///
  /// In ar, this message translates to:
  /// **'ادخل رمز التحقق القادم من العميل'**
  String get verifyEnterCode;

  /// No description provided for @verifyCodeShort.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق قصير جداً'**
  String get verifyCodeShort;

  /// No description provided for @showCode.
  ///
  /// In ar, this message translates to:
  /// **'إظهار الرمز'**
  String get showCode;

  /// No description provided for @hideCode.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء الرمز'**
  String get hideCode;

  /// No description provided for @trackStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة الشحنة'**
  String get trackStatus;

  /// No description provided for @trackSender.
  ///
  /// In ar, this message translates to:
  /// **'المرسل'**
  String get trackSender;

  /// No description provided for @trackParcelsCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد الطرود'**
  String get trackParcelsCount;

  /// No description provided for @trackingTabTitle.
  ///
  /// In ar, this message translates to:
  /// **'تتبع الشحنات'**
  String get trackingTabTitle;

  /// No description provided for @trackingEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد شحنات بعد'**
  String get trackingEmpty;

  /// No description provided for @trackShipmentAction.
  ///
  /// In ar, this message translates to:
  /// **'تتبع الشحنة'**
  String get trackShipmentAction;

  /// No description provided for @untrackShipmentAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التتبع'**
  String get untrackShipmentAction;

  /// No description provided for @trackingLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الشحنات. تحقق من اتصالك وحاول مرة أخرى'**
  String get trackingLoadError;

  /// No description provided for @retryAction.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retryAction;

  /// No description provided for @trackingSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز الشحنة (مثال: YB-XXXXXX)'**
  String get trackingSearchHint;

  /// No description provided for @trackingNotFound.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على شحنة برمز الشحنة \"{code}\"'**
  String trackingNotFound(String code);

  /// No description provided for @trackingNoEvents.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أحداث تتبع بعد'**
  String get trackingNoEvents;

  /// No description provided for @trackExpectedDelivery.
  ///
  /// In ar, this message translates to:
  /// **'التسليم المتوقع: {date}'**
  String trackExpectedDelivery(String date);

  /// No description provided for @evShipmentCreated.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء الشحنة'**
  String get evShipmentCreated;

  /// No description provided for @evShipmentEdited.
  ///
  /// In ar, this message translates to:
  /// **'تم تعديل الشحنة'**
  String get evShipmentEdited;

  /// No description provided for @evToDestination.
  ///
  /// In ar, this message translates to:
  /// **'إلى الوجهة'**
  String get evToDestination;

  /// No description provided for @histTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل الشحنات'**
  String get histTitle;

  /// No description provided for @histSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث برمز الشحنة أو الهاتف...'**
  String get histSearch;

  /// No description provided for @histAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get histAll;

  /// No description provided for @histFavorites.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get histFavorites;

  /// No description provided for @histSent.
  ///
  /// In ar, this message translates to:
  /// **'المرسلة'**
  String get histSent;

  /// No description provided for @histIncoming.
  ///
  /// In ar, this message translates to:
  /// **'الواردة'**
  String get histIncoming;

  /// No description provided for @histIncomingEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد شحنات واردة'**
  String get histIncomingEmpty;

  /// No description provided for @histEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد شحنات مطابقة'**
  String get histEmpty;

  /// No description provided for @histDelivered.
  ///
  /// In ar, this message translates to:
  /// **'مسلمة'**
  String get histDelivered;

  /// No description provided for @notifTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notifTitle;

  /// No description provided for @notifSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابحث في الإشعارات...'**
  String get notifSearch;

  /// No description provided for @notifEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات مطابقة'**
  String get notifEmpty;

  /// No description provided for @markAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get markAllRead;

  /// No description provided for @pmAnotherAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان آخر'**
  String get pmAnotherAddress;

  /// No description provided for @pickupFromSender.
  ///
  /// In ar, this message translates to:
  /// **'استلام الطرد من المرسل'**
  String get pickupFromSender;

  /// No description provided for @parcelType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الطرد'**
  String get parcelType;

  /// No description provided for @reviewOrder.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة الطلب'**
  String get reviewOrder;

  /// No description provided for @receivedScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'استلام الشحنة'**
  String get receivedScreenTitle;

  /// No description provided for @deliveredScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسليم الشحنة'**
  String get deliveredScreenTitle;

  /// No description provided for @parcelNumber.
  ///
  /// In ar, this message translates to:
  /// **'الطرد {n}'**
  String parcelNumber(int n);

  /// No description provided for @trackingTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز الشحنة {id}'**
  String trackingTitle(String id);

  /// No description provided for @priceRial.
  ///
  /// In ar, this message translates to:
  /// **'{amount} ريال'**
  String priceRial(String amount);

  /// No description provided for @weightKg.
  ///
  /// In ar, this message translates to:
  /// **'{w} كجم'**
  String weightKg(String w);

  /// No description provided for @receivedHeadline.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام {label} من العميل'**
  String receivedHeadline(String label);

  /// No description provided for @deliveredHeadline.
  ///
  /// In ar, this message translates to:
  /// **'تم تسليم {label} للموصل'**
  String deliveredHeadline(String label);

  /// No description provided for @phoneVerifyTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحقق من رقم الهاتف'**
  String get phoneVerifyTitle;

  /// No description provided for @phoneVerifyHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق الخاص برقم هاتفك'**
  String get phoneVerifyHint;

  /// No description provided for @phoneResend.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الكود'**
  String get phoneResend;

  /// No description provided for @phoneResendIn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {time}'**
  String phoneResendIn(String time);

  /// No description provided for @phoneWrongCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق غير صحيح، حاول مجدداً.'**
  String get phoneWrongCode;

  /// No description provided for @phoneTooManyAttempts.
  ///
  /// In ar, this message translates to:
  /// **'تجاوزت عدد المحاولات المسموح، اطلب رمزاً جديداً.'**
  String get phoneTooManyAttempts;

  /// No description provided for @phoneAttemptsLeft.
  ///
  /// In ar, this message translates to:
  /// **'المحاولات المتبقية: {label}'**
  String phoneAttemptsLeft(String label);

  /// No description provided for @phoneCodeSending.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ إرسال الرمز...'**
  String get phoneCodeSending;

  /// No description provided for @phoneVerifying.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحقق...'**
  String get phoneVerifying;

  /// No description provided for @termsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get termsTitle;

  /// No description provided for @termsClause1.
  ///
  /// In ar, this message translates to:
  /// **'المستخدم مسؤول عن جميع المعلومات التي يقوم بإدخالها.'**
  String get termsClause1;

  /// No description provided for @termsClause2.
  ///
  /// In ar, this message translates to:
  /// **'في حالة تم إدخال موقع خاطئ يتحمل المستخدم المسؤولية ويقوم بدفع غرامة مقابل ذلك أو يتم حظر حسابه وذلك حسب الوضع.'**
  String get termsClause2;

  /// No description provided for @photoSourceTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر مصدر الصورة'**
  String get photoSourceTitle;

  /// No description provided for @photoCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get photoCamera;

  /// No description provided for @photoGallery.
  ///
  /// In ar, this message translates to:
  /// **'المعرض'**
  String get photoGallery;

  /// No description provided for @pricesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قائمة أسعار الشحن'**
  String get pricesTitle;

  /// No description provided for @pricesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أسعار شحن متاحة حالياً.'**
  String get pricesEmpty;

  /// No description provided for @pricesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الأسعار. تحقق من اتصالك وحاول مرة أخرى.'**
  String get pricesLoadError;

  /// No description provided for @pricesCachedNote.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار من آخر تحميل'**
  String get pricesCachedNote;

  /// No description provided for @priceFlat.
  ///
  /// In ar, this message translates to:
  /// **'السعر الثابت'**
  String get priceFlat;

  /// No description provided for @pricePerKgLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعر لكل كيلو'**
  String get pricePerKgLabel;

  /// No description provided for @intraCityPriceTitle.
  ///
  /// In ar, this message translates to:
  /// **'سعر التوصيل داخل المدينة'**
  String get intraCityPriceTitle;

  /// No description provided for @intraCityPriceExplain.
  ///
  /// In ar, this message translates to:
  /// **'هذا ما تدفعه عندما يأتي الموصل إليك ويستلم الشحنة من منزلك داخل مدينتك، ويُضاف إلى سعر الشحن عند طلب الاستلام من المنزل.'**
  String get intraCityPriceExplain;

  /// No description provided for @interCityPriceTitle.
  ///
  /// In ar, this message translates to:
  /// **'أسعار الشحن بين المدن'**
  String get interCityPriceTitle;

  /// No description provided for @myCityPrice.
  ///
  /// In ar, this message translates to:
  /// **'مدينتك'**
  String get myCityPrice;

  /// No description provided for @priceNotSetYet.
  ///
  /// In ar, this message translates to:
  /// **'غير محدد بعد'**
  String get priceNotSetYet;

  /// No description provided for @intraCitySearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن مدينة أو مديرية'**
  String get intraCitySearchHint;

  /// No description provided for @intraCityNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مدينة أو مديرية بهذا الاسم.'**
  String get intraCityNoResults;

  /// No description provided for @recipientLookupTitle.
  ///
  /// In ar, this message translates to:
  /// **'رقم المستلم'**
  String get recipientLookupTitle;

  /// No description provided for @recipientLookupHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم هاتف المستلم'**
  String get recipientLookupHint;

  /// No description provided for @recipientSearchButton.
  ///
  /// In ar, this message translates to:
  /// **'بحث'**
  String get recipientSearchButton;

  /// No description provided for @recipientNotFound.
  ///
  /// In ar, this message translates to:
  /// **'الرقم غير مسجل'**
  String get recipientNotFound;

  /// No description provided for @recipientAutofillTitle.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد تعبئة بيانات المستلم تلقائياً؟'**
  String get recipientAutofillTitle;

  /// No description provided for @recipientAutofillYes.
  ///
  /// In ar, this message translates to:
  /// **'تعبئة تلقائياً'**
  String get recipientAutofillYes;

  /// No description provided for @recipientAutofillNo.
  ///
  /// In ar, this message translates to:
  /// **'إدخال يدوي'**
  String get recipientAutofillNo;

  /// No description provided for @recipientSearching.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ البحث...'**
  String get recipientSearching;

  /// No description provided for @requestNewType.
  ///
  /// In ar, this message translates to:
  /// **'طلب نوع جديد'**
  String get requestNewType;

  /// No description provided for @requestNewTypeTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب نوع طرد جديد'**
  String get requestNewTypeTitle;

  /// No description provided for @requestTypeNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم النوع المطلوب'**
  String get requestTypeNameLabel;

  /// No description provided for @requestTypeNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل اسم النوع المطلوب.'**
  String get requestTypeNameRequired;

  /// No description provided for @requestTypeDescLabel.
  ///
  /// In ar, this message translates to:
  /// **'وصف (اختياري)'**
  String get requestTypeDescLabel;

  /// No description provided for @requestTypeSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك'**
  String get requestTypeSent;

  /// No description provided for @requestTypeFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إرسال الطلب، حاول مجدداً.'**
  String get requestTypeFailed;

  /// No description provided for @availableDatesLoading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تحميل التواريخ المتاحة...'**
  String get availableDatesLoading;

  /// No description provided for @availableDatesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تواريخ متاحة للفرع المحدد.'**
  String get availableDatesEmpty;

  /// No description provided for @availableDatesError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل التواريخ المتاحة، حاول مجدداً.'**
  String get availableDatesError;

  /// No description provided for @pickupOtpTitle.
  ///
  /// In ar, this message translates to:
  /// **'رمز الاستلام'**
  String get pickupOtpTitle;

  /// No description provided for @pickupOtpHint.
  ///
  /// In ar, this message translates to:
  /// **'أعطِ هذا الرمز للموصّل عند الاستلام.'**
  String get pickupOtpHint;

  /// No description provided for @pickupOtpNotAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لم يصل رمز الاستلام بعد'**
  String get pickupOtpNotAvailable;

  /// No description provided for @homeDeliveryTitle.
  ///
  /// In ar, this message translates to:
  /// **'توصيل للمنزل'**
  String get homeDeliveryTitle;

  /// No description provided for @homeDeliveryNoAddress.
  ///
  /// In ar, this message translates to:
  /// **'ليس لدي عنوان في التطبيق'**
  String get homeDeliveryNoAddress;

  /// No description provided for @homeDeliveryChangeAddress.
  ///
  /// In ar, this message translates to:
  /// **'تغيير العنوان'**
  String get homeDeliveryChangeAddress;

  /// No description provided for @homeDeliveryUseSaved.
  ///
  /// In ar, this message translates to:
  /// **'استخدام العنوان المحفوظ'**
  String get homeDeliveryUseSaved;

  /// No description provided for @homeDeliveryNewAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان جديد'**
  String get homeDeliveryNewAddress;

  /// No description provided for @homeDeliveryRequestedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم طلب التوصيل للمنزل بنجاح.'**
  String get homeDeliveryRequestedMsg;

  /// No description provided for @homeDeliveryCancelledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء طلب التوصيل للمنزل.'**
  String get homeDeliveryCancelledMsg;

  /// No description provided for @homeDeliveryCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التوصيل للمنزل'**
  String get homeDeliveryCancel;

  /// No description provided for @homeDeliveryRequest.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التوصيل للمنزل'**
  String get homeDeliveryRequest;

  /// No description provided for @homeDeliveryFeeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رسوم التوصيل إلى المنزل'**
  String get homeDeliveryFeeLabel;

  /// No description provided for @homeDeliveryFeeNote.
  ///
  /// In ar, this message translates to:
  /// **'يدفع المستلم هذه الرسوم فقط عند الاستلام، وهي منفصلة عن سعر الشحنة.'**
  String get homeDeliveryFeeNote;

  /// No description provided for @homeDeliveryFeeUnset.
  ///
  /// In ar, this message translates to:
  /// **'لم تحدد بعد'**
  String get homeDeliveryFeeUnset;

  /// No description provided for @homeDeliveryFeeChooseAddress.
  ///
  /// In ar, this message translates to:
  /// **'اختر العنوان لعرض الرسوم'**
  String get homeDeliveryFeeChooseAddress;

  /// No description provided for @homeDeliveryPrepaidToggle.
  ///
  /// In ar, this message translates to:
  /// **'أدفع رسوم توصيل المستلم إلى منزله'**
  String get homeDeliveryPrepaidToggle;

  /// No description provided for @homeDeliveryPrepaidNote.
  ///
  /// In ar, this message translates to:
  /// **'ستدفع هذه الرسوم أنت، ولن يدفع المستلم شيئاً عند التوصيل إلى منزله.'**
  String get homeDeliveryPrepaidNote;

  /// No description provided for @homeDeliveryPaidBySender.
  ///
  /// In ar, this message translates to:
  /// **'مدفوعة من المرسل'**
  String get homeDeliveryPaidBySender;

  /// No description provided for @homeDeliveryFeeChooseBranch.
  ///
  /// In ar, this message translates to:
  /// **'اختر فرع التسليم لعرض الرسوم'**
  String get homeDeliveryFeeChooseBranch;

  /// No description provided for @shipmentEditAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الشحنة'**
  String get shipmentEditAction;

  /// No description provided for @shipmentDeleteAction.
  ///
  /// In ar, this message translates to:
  /// **'حذف الشحنة'**
  String get shipmentDeleteAction;

  /// No description provided for @stAtSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'في فرع الإرسال'**
  String get stAtSourceBranch;

  /// No description provided for @stInTransit.
  ///
  /// In ar, this message translates to:
  /// **'في طريقها إلى فرع التسليم'**
  String get stInTransit;

  /// No description provided for @stAtDestBranch.
  ///
  /// In ar, this message translates to:
  /// **'في فرع التسليم'**
  String get stAtDestBranch;

  /// No description provided for @stOutForDelivery.
  ///
  /// In ar, this message translates to:
  /// **'في طريقها إلى المستلم'**
  String get stOutForDelivery;

  /// No description provided for @stDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم'**
  String get stDelivered;

  /// No description provided for @stCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get stCancelled;

  /// No description provided for @stUnknown.
  ///
  /// In ar, this message translates to:
  /// **'حالة غير معروفة'**
  String get stUnknown;

  /// No description provided for @shipmentDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الشحنة'**
  String get shipmentDetailsTitle;

  /// No description provided for @timelineTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسار الشحنة'**
  String get timelineTitle;

  /// No description provided for @loadErrorRetry.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر التحميل، تحقق من الاتصال وحاول مجدداً.'**
  String get loadErrorRetry;

  /// No description provided for @createShipmentFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر إرسال الطلب، تأكد من الاتصال وحاول مجدداً.'**
  String get createShipmentFailed;

  /// No description provided for @branchesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الفروع، حاول مجدداً.'**
  String get branchesLoadError;

  /// No description provided for @citiesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل المدن، حاول مجدداً.'**
  String get citiesLoadError;

  /// No description provided for @parcelTypesLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل أنواع الطرود، حاول مجدداً.'**
  String get parcelTypesLoadError;

  /// No description provided for @registeredAddressLabel.
  ///
  /// In ar, this message translates to:
  /// **'العنوان المسجل'**
  String get registeredAddressLabel;

  /// No description provided for @chooseBranch.
  ///
  /// In ar, this message translates to:
  /// **'اختر الفرع'**
  String get chooseBranch;

  /// No description provided for @copyCode.
  ///
  /// In ar, this message translates to:
  /// **'نسخ الرمز'**
  String get copyCode;

  /// No description provided for @stAwaitingPickup.
  ///
  /// In ar, this message translates to:
  /// **'عند المرسل'**
  String get stAwaitingPickup;

  /// No description provided for @stToSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'في طريقها إلى فرع الإرسال'**
  String get stToSourceBranch;

  /// No description provided for @stOnHold.
  ///
  /// In ar, this message translates to:
  /// **'معلقة'**
  String get stOnHold;

  /// No description provided for @stDescAwaitingPickup.
  ///
  /// In ar, this message translates to:
  /// **'الشحنة ما زالت لدى المرسل، وينتظر وصول المندوب لاستلامها.'**
  String get stDescAwaitingPickup;

  /// No description provided for @stDescToSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'استلم المندوب الشحنة من المرسل ويتجه بها إلى فرع الإرسال.'**
  String get stDescToSourceBranch;

  /// No description provided for @stDescAtSourceBranch.
  ///
  /// In ar, this message translates to:
  /// **'وصلت الشحنة إلى فرع الإرسال.'**
  String get stDescAtSourceBranch;

  /// No description provided for @stDescInTransit.
  ///
  /// In ar, this message translates to:
  /// **'غادرت الشحنة فرع الإرسال باتجاه فرع التسليم.'**
  String get stDescInTransit;

  /// No description provided for @stDescAtDestBranch.
  ///
  /// In ar, this message translates to:
  /// **'وصلت الشحنة إلى الفرع الذي سيجهزها للتسليم.'**
  String get stDescAtDestBranch;

  /// No description provided for @stDescOutForDelivery.
  ///
  /// In ar, this message translates to:
  /// **'استلم مندوب التوصيل الشحنة من فرع التسليم ويتجه بها إلى المستلم.'**
  String get stDescOutForDelivery;

  /// No description provided for @stDescDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم تسليم الشحنة إلى المستلم بنجاح.'**
  String get stDescDelivered;

  /// No description provided for @stDescCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ألغيت الشحنة قبل إتمامها.'**
  String get stDescCancelled;

  /// No description provided for @stDescOnHold.
  ///
  /// In ar, this message translates to:
  /// **'توجد مشكلة تتطلب تدخلاً من الإدارة.'**
  String get stDescOnHold;

  /// No description provided for @statusGuideTitle.
  ///
  /// In ar, this message translates to:
  /// **'شرح حالات الشحنة'**
  String get statusGuideTitle;

  /// No description provided for @statusGuideAction.
  ///
  /// In ar, this message translates to:
  /// **'شرح الحالات'**
  String get statusGuideAction;

  /// No description provided for @shipmentCancelAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الشحنة'**
  String get shipmentCancelAction;

  /// No description provided for @shipmentReactivateAction.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تفعيل الشحنة'**
  String get shipmentReactivateAction;

  /// No description provided for @shipmentDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الشحنة؟'**
  String get shipmentDeleteConfirmTitle;

  /// No description provided for @permanentDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف نهائي؟'**
  String get permanentDeleteConfirmTitle;

  /// No description provided for @shipmentDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف الشحنة ولن تظهر في حسابك، ولا يمكن التراجع عن ذلك من التطبيق. إن أردت إيقافها فقط مع إمكانية إعادة تفعيلها فاختر «إلغاء الشحنة».'**
  String get shipmentDeleteConfirmBody;

  /// No description provided for @shipmentCancelConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الشحنة؟'**
  String get shipmentCancelConfirmTitle;

  /// No description provided for @shipmentCancelConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'لن يُرسل مندوب لاستلام الشحنة، وستبقى الشحنة محفوظة ويمكنك إعادة تفعيلها بنفسك لاحقاً لاستكمال رحلتها.'**
  String get shipmentCancelConfirmBody;

  /// No description provided for @shipmentReactivateConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تفعيل الشحنة؟'**
  String get shipmentReactivateConfirmTitle;

  /// No description provided for @shipmentReactivateConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'ستعود الشحنة إلى حالة «عند المرسل» وتستكمل رحلتها.'**
  String get shipmentReactivateConfirmBody;

  /// No description provided for @shipmentDeletedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الشحنة.'**
  String get shipmentDeletedMsg;

  /// No description provided for @shipmentCancelledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الشحنة'**
  String get shipmentCancelledMsg;

  /// No description provided for @shipmentReactivatedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تمت إعادة تفعيل الشحنة.'**
  String get shipmentReactivatedMsg;

  /// No description provided for @shipmentUpdatedMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ تعديلات الشحنة.'**
  String get shipmentUpdatedMsg;

  /// No description provided for @editShipmentTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الشحنة'**
  String get editShipmentTitle;

  /// No description provided for @saveChangesAction.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديلات'**
  String get saveChangesAction;

  /// No description provided for @iAmPickupPerson.
  ///
  /// In ar, this message translates to:
  /// **'أنا الشخص الموجود'**
  String get iAmPickupPerson;

  /// No description provided for @branchWorkingHours.
  ///
  /// In ar, this message translates to:
  /// **'دوام الفرع في هذا اليوم: {hours}'**
  String branchWorkingHours(String hours);

  /// No description provided for @pickupDateInvalid.
  ///
  /// In ar, this message translates to:
  /// **'هذا التاريخ غير متاح للاستلام: اختر يوم دوام في الفرع وليس يوم عطلة.'**
  String get pickupDateInvalid;

  /// No description provided for @pickupDatePast.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن اختيار تاريخ في الماضي.'**
  String get pickupDatePast;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @showPassword.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get hidePassword;

  /// No description provided for @uploadPhotoHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لرفع الصورة'**
  String get uploadPhotoHint;

  /// No description provided for @changePhoto.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لتغيير الصورة'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In ar, this message translates to:
  /// **'حذف الصورة'**
  String get removePhoto;

  /// No description provided for @photoDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُحذف الصورة من هذا النموذج نهائياً ولا يمكن التراجع عن ذلك.'**
  String get photoDeleteConfirmBody;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get forgotPasswordLink;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'استعادة كلمة المرور'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم هاتفك'**
  String get forgotPasswordHint;

  /// No description provided for @sendCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'إرسال رمز التحقق'**
  String get sendCodeButton;

  /// No description provided for @resetCodeSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال رمز التحقق إلى رقم هاتفك'**
  String get resetCodeSent;

  /// No description provided for @changePhoneNumber.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get changePhoneNumber;

  /// No description provided for @smsCodeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get smsCodeLabel;

  /// No description provided for @smsCodeRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق المرسل إليك'**
  String get smsCodeRequired;

  /// No description provided for @smsCodeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق غير صحيح، تأكد من الأرقام وحاول مجدداً'**
  String get smsCodeInvalid;

  /// No description provided for @newPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPasswordLabel;

  /// No description provided for @newPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور الجديدة'**
  String get newPasswordRequired;

  /// No description provided for @newPasswordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل'**
  String get newPasswordTooShort;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور الجديدة'**
  String get confirmPasswordLabel;

  /// No description provided for @confirmPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أكّد كلمة المرور الجديدة'**
  String get confirmPasswordRequired;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get passwordsDoNotMatch;

  /// No description provided for @resetPasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'تعيين كلمة المرور'**
  String get resetPasswordButton;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور بنجاح. سجّل الدخول الآن بكلمة المرور الجديدة.'**
  String get passwordResetSuccess;

  /// No description provided for @resendCodeButton.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الرمز'**
  String get resendCodeButton;

  /// No description provided for @changePasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get currentPasswordLabel;

  /// No description provided for @currentPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور الحالية'**
  String get currentPasswordRequired;

  /// No description provided for @passwordSameAsCurrent.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة يجب أن تختلف عن الحالية'**
  String get passwordSameAsCurrent;

  /// No description provided for @changePasswordButton.
  ///
  /// In ar, this message translates to:
  /// **'حفظ كلمة المرور الجديدة'**
  String get changePasswordButton;

  /// No description provided for @passwordChangedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور بنجاح.'**
  String get passwordChangedSuccess;

  /// No description provided for @okButton.
  ///
  /// In ar, this message translates to:
  /// **'حسناً'**
  String get okButton;

  /// No description provided for @otpSentToPhone.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق المرسل إلى رقم هاتفك'**
  String get otpSentToPhone;

  /// No description provided for @otpNotReceived.
  ///
  /// In ar, this message translates to:
  /// **'لم يصلك الرمز؟'**
  String get otpNotReceived;

  /// No description provided for @otpExpiresIn.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي الرمز خلال {time}'**
  String otpExpiresIn(String time);

  /// No description provided for @otpExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية الرمز، اطلب رمزاً جديداً.'**
  String get otpExpired;

  /// No description provided for @otpEnterShipmentCode.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رمز التحقق الخاص بالشحنة لإتمام الاستلام.'**
  String get otpEnterShipmentCode;

  /// No description provided for @codeVerified.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق من الرمز'**
  String get codeVerified;

  /// No description provided for @passwordRuleMin8.
  ///
  /// In ar, this message translates to:
  /// **'8 أحرف على الأقل'**
  String get passwordRuleMin8;

  /// No description provided for @homeAddressTitle.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get homeAddressTitle;

  /// No description provided for @homeAddressSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get homeAddressSubtitle;

  /// No description provided for @verifiedSince.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل منذ'**
  String get verifiedSince;

  /// No description provided for @accountEditStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة طلب التعديل'**
  String get accountEditStatus;

  /// No description provided for @accountEditRequestDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الطلب'**
  String get accountEditRequestDate;

  /// No description provided for @accountEditReviewedDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ المراجعة'**
  String get accountEditReviewedDate;

  /// No description provided for @accountEditNewRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب تعديل جديد'**
  String get accountEditNewRequest;

  /// No description provided for @settingsFavoritesSuggestions.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المفضلة والاقتراحات'**
  String get settingsFavoritesSuggestions;

  /// No description provided for @settingsManageFavorites.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المفضلة'**
  String get settingsManageFavorites;

  /// No description provided for @settingsManageSuggestions.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الاقتراحات'**
  String get settingsManageSuggestions;

  /// No description provided for @settingsPrivacySecurity.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية والأمان'**
  String get settingsPrivacySecurity;

  /// No description provided for @settingsTerms.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get settingsTerms;

  /// No description provided for @settingsAdditional.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات إضافية'**
  String get settingsAdditional;

  /// No description provided for @settingsNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get settingsNotifications;

  /// No description provided for @settingsPrices.
  ///
  /// In ar, this message translates to:
  /// **'أسعار الشحن والتوصيل'**
  String get settingsPrices;

  /// No description provided for @settingsSupport.
  ///
  /// In ar, this message translates to:
  /// **'الدعم والمساعدة'**
  String get settingsSupport;

  /// No description provided for @settingsFaq.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة الشائعة'**
  String get settingsFaq;

  /// No description provided for @settingsBranches.
  ///
  /// In ar, this message translates to:
  /// **'فروعنا'**
  String get settingsBranches;

  /// No description provided for @branchesSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم الفرع أو المدينة أو المديرية'**
  String get branchesSearchHint;

  /// No description provided for @branchesNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا فروع تطابق بحثك.'**
  String get branchesNoResults;

  /// No description provided for @settingsSendReport.
  ///
  /// In ar, this message translates to:
  /// **'أرسل بلاغاً أو اقتراحاً'**
  String get settingsSendReport;

  /// No description provided for @settingsCustomize.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص التطبيق'**
  String get settingsCustomize;

  /// No description provided for @settingsAppearance.
  ///
  /// In ar, this message translates to:
  /// **'مظهر التطبيق'**
  String get settingsAppearance;

  /// No description provided for @settingsLanguage.
  ///
  /// In ar, this message translates to:
  /// **'لغة التطبيق'**
  String get settingsLanguage;

  /// No description provided for @favoritesTitle.
  ///
  /// In ar, this message translates to:
  /// **'شحناتي المفضلة'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد شحنات مفضلة بعد'**
  String get favoritesEmpty;

  /// No description provided for @favoritesRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المفضلة'**
  String get favoritesRemove;

  /// No description provided for @suggestionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاقتراحات والبلاغات'**
  String get suggestionsTitle;

  /// No description provided for @suggestionCategory.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get suggestionCategory;

  /// No description provided for @suggestionCategorySuggestion.
  ///
  /// In ar, this message translates to:
  /// **'اقتراح'**
  String get suggestionCategorySuggestion;

  /// No description provided for @suggestionCategoryReport.
  ///
  /// In ar, this message translates to:
  /// **'بلاغ عن مشكلة'**
  String get suggestionCategoryReport;

  /// No description provided for @suggestionMessage.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اقتراحك أو بلاغك'**
  String get suggestionMessage;

  /// No description provided for @suggestionSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get suggestionSend;

  /// No description provided for @suggestionSent.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا اقتراحك، شكراً لك.'**
  String get suggestionSent;

  /// No description provided for @suggestionsMine.
  ///
  /// In ar, this message translates to:
  /// **'ما أرسلته'**
  String get suggestionsMine;

  /// No description provided for @suggestionsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم ترسل شيئاً بعد.'**
  String get suggestionsEmpty;

  /// No description provided for @suggestionStatusNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get suggestionStatusNew;

  /// No description provided for @suggestionStatusRead.
  ///
  /// In ar, this message translates to:
  /// **'اطّلع عليه فريقنا'**
  String get suggestionStatusRead;

  /// No description provided for @faqQ1.
  ///
  /// In ar, this message translates to:
  /// **'كيف تُحسب أسعار الشحن؟'**
  String get faqQ1;

  /// No description provided for @faqA1.
  ///
  /// In ar, this message translates to:
  /// **'بين مدينتين بسعر الكيلو، وداخل المدينة نفسها بين مديريتين بسعر التوصيل داخل المدينة إن لم يكن لهما سعر نقل خاص بين الفرعين. تجد الأسعار في إعدادات إضافية.'**
  String get faqA1;

  /// No description provided for @faqQ2.
  ///
  /// In ar, this message translates to:
  /// **'متى يظهر وزن شحنتي وسعرها؟'**
  String get faqQ2;

  /// No description provided for @faqA2.
  ///
  /// In ar, this message translates to:
  /// **'بعد وزنها فعلاً عند الاستلام من منزلك أو في الفرع، لا قبل ذلك.'**
  String get faqA2;

  /// No description provided for @faqQ3.
  ///
  /// In ar, this message translates to:
  /// **'كيف يستلم المستلم شحنته؟'**
  String get faqQ3;

  /// No description provided for @faqA3.
  ///
  /// In ar, this message translates to:
  /// **'من فرع التسليم برمز التسليم، أو يطلب التوصيل إلى منزله من التطبيق إن كان مسجلاً وتُحسب رسوم التوصيل داخل مديريته أو مدينته.'**
  String get faqA3;

  /// No description provided for @faqQ4.
  ///
  /// In ar, this message translates to:
  /// **'لماذا لا أستطيع تعديل بيانات حسابي مباشرة؟'**
  String get faqQ4;

  /// No description provided for @faqA4.
  ///
  /// In ar, this message translates to:
  /// **'ترسل طلب تعديل من المعلومات الشخصية، ويراجعه مدير النظام ويعتمده فتتحدث بياناتك تلقائياً. عنوانك تستطيع تعديله دائماً بنفسك.'**
  String get faqA4;

  /// No description provided for @faqQ5.
  ///
  /// In ar, this message translates to:
  /// **'حسابي بانتظار التفعيل، ماذا أفعل؟'**
  String get faqQ5;

  /// No description provided for @faqA5.
  ///
  /// In ar, this message translates to:
  /// **'يراجع مدير النظام بياناتك ويفعّل حسابك، وسيصلك إشعار. حتى ذلك الحين تستطيع متابعة الإشعارات وتعديل عنوانك وطلب تعديل بياناتك.'**
  String get faqA5;

  /// No description provided for @supportBranchesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا فروع مسجلة بعد.'**
  String get supportBranchesEmpty;

  /// No description provided for @biometricLogin.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بالبصمة'**
  String get biometricLogin;

  /// No description provided for @biometricReason.
  ///
  /// In ar, this message translates to:
  /// **'أكّد هويتك بالبصمة لتسجيل الدخول'**
  String get biometricReason;

  /// No description provided for @biometricEnableReason.
  ///
  /// In ar, this message translates to:
  /// **'أكّد هويتك بالبصمة لتفعيل الدخول بالبصمة'**
  String get biometricEnableReason;

  /// No description provided for @biometricPasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور لتفعيل البصمة'**
  String get biometricPasswordTitle;

  /// No description provided for @biometricEnabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل الدخول بالبصمة'**
  String get biometricEnabledMsg;

  /// No description provided for @biometricDisabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف الدخول بالبصمة'**
  String get biometricDisabledMsg;

  /// No description provided for @biometricFailed.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم التعرف على البصمة، حاول مرة أخرى أو سجّل بكلمة المرور'**
  String get biometricFailed;

  /// No description provided for @biometricUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'البصمة غير متاحة على هذا الجهاز'**
  String get biometricUnavailable;

  /// No description provided for @enableAction.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل'**
  String get enableAction;

  /// No description provided for @biometricLoginSetting.
  ///
  /// In ar, this message translates to:
  /// **'استخدام البصمة لتسجيل الدخول'**
  String get biometricLoginSetting;

  /// No description provided for @biometricConfirmSetting.
  ///
  /// In ar, this message translates to:
  /// **'استخدام البصمة لتأكيد العمليات'**
  String get biometricConfirmSetting;

  /// No description provided for @biometricConfirmReason.
  ///
  /// In ar, this message translates to:
  /// **'أكّد العملية بالبصمة'**
  String get biometricConfirmReason;

  /// No description provided for @biometricConfirmEnabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل تأكيد العمليات بالبصمة'**
  String get biometricConfirmEnabledMsg;

  /// No description provided for @biometricConfirmDisabledMsg.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف تأكيد العمليات بالبصمة'**
  String get biometricConfirmDisabledMsg;

  /// No description provided for @notifFilter.
  ///
  /// In ar, this message translates to:
  /// **'فلترة الإشعارات'**
  String get notifFilter;

  /// No description provided for @filterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get filterAll;

  /// No description provided for @filterLastDay.
  ///
  /// In ar, this message translates to:
  /// **'آخر يوم'**
  String get filterLastDay;

  /// No description provided for @filterLastWeek.
  ///
  /// In ar, this message translates to:
  /// **'آخر أسبوع'**
  String get filterLastWeek;

  /// No description provided for @filterLastMonth.
  ///
  /// In ar, this message translates to:
  /// **'آخر شهر'**
  String get filterLastMonth;

  /// No description provided for @filterUnread.
  ///
  /// In ar, this message translates to:
  /// **'غير المقروءة'**
  String get filterUnread;

  /// No description provided for @refreshAction.
  ///
  /// In ar, this message translates to:
  /// **'تحديث'**
  String get refreshAction;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
