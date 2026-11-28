import 'package:dahah/core/errors/exceptions.dart';
import 'package:dahah/core/errors/failure.dart';

class ErrorMapper {
  static String getArabicMessage(Object error) {
    if (error is Failure) {
      // If the failure already has a specific message that should be mapped, we could do it here.
      // For now, if it's already localized, we return it, else we return a generic message.
      // Assuming failure messages from backend might not be Arabic, we can provide a fallback.
      return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.'; 
    } else if (error is ConnectionErrorException ||
        error is ConnectionTimeoutException ||
        error is SendTimeoutException ||
        error is ReceiveTimeoutException) {
      return 'خطأ في الاتصال بالشبكة. يرجى التحقق من اتصالك بالإنترنت.';
    } else if (error is UnauthorizedException || error is ForbiddenException) {
      return 'غير مصرح لك بالقيام بهذه العملية. يرجى تسجيل الدخول مجدداً.';
    } else if (error is NotFoundException) {
      return 'المورد المطلوب غير موجود.';
    } else if (error is ConflictException) {
      return 'حدث تعارض في البيانات.';
    } else if (error is CancelException) {
      return 'تم إلغاء الطلب.';
    } else if (error is BadResponseException || error is BadCertificateException) {
      return 'استجابة غير صالحة من الخادم.';
    } else if (error is DuplicateIdException) {
      return 'هذا المعرف مستخدم بالفعل.';
    } else if (error is FailedGenerateUniqueIdException) {
      return 'فشل في إنشاء معرف فريد.';
    } else if (error is ServerException) {
      // You can also try to use the errorModel.errorMessage if the backend sends Arabic
      final serverMsg = error.errorModel.errorMessage;
      if (serverMsg.isNotEmpty) {
        // Here you might want to return serverMsg if backend is localized,
        // otherwise return a generic Arabic message. We return serverMsg
        // as a fallback if the backend provides user-friendly messages.
        return serverMsg;
      }
      return 'حدث خطأ في الخادم.';
    } else if (error is CacheException) {
      return 'حدث خطأ أثناء جلب البيانات من الذاكرة المؤقتة.';
    }

    return 'حدث خطأ غير معروف.';
  }
}
