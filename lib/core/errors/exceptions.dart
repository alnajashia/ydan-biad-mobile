import 'package:dahah/core/errors/error_model.dart';
import 'package:dio/dio.dart';



//!ServerException
class ServerException implements Exception {
  final ErrorModel errorModel;

  ServerException(this.errorModel);

  @override
  String toString() => errorModel.errorMessage;
}

class CacheException implements Exception {
  final String message;

  CacheException({required this.message});

  @override
  String toString() => message;
}


class DuplicateIdException extends CacheException {
  DuplicateIdException()
      : super(message: 'Duplicate id');
}
class FailedGenerateUniqueIdException extends CacheException {
  FailedGenerateUniqueIdException()
      : super(message: 'Failed to generate unique id');
}


class BadCertificateException extends ServerException {
  BadCertificateException(super.errorModel);
}

class ConnectionTimeoutException extends ServerException {
  ConnectionTimeoutException(super.errorModel);
}

class BadResponseException extends ServerException {
  BadResponseException(super.errorModel);
}

class ReceiveTimeoutException extends ServerException {
  ReceiveTimeoutException(super.errorModel);
}

class ConnectionErrorException extends ServerException {
  ConnectionErrorException(super.errorModel);
}

class SendTimeoutException extends ServerException {
  SendTimeoutException(super.errorModel);
}

class UnauthorizedException extends ServerException {
  UnauthorizedException(super.errorModel);
}

class ForbiddenException extends ServerException {
  ForbiddenException(super.errorModel);
}

class NotFoundException extends ServerException {
  NotFoundException(super.errorModel);
}

class ConflictException extends ServerException {
  ConflictException(super.errorModel);
}

class CancelException extends ServerException {
  CancelException(super.errorModel);
}

class UnknownException extends ServerException {
  UnknownException(super.errorModel);
}

void handleDioException(DioException e) {
  ErrorModel error = ErrorModel(
    status: e.response?.statusCode ?? 500,
    errorMessage:
        e.response?.data?['message'] ??
        e.message ??
        'Unknown error',
  );

  switch (e.type) {
    case DioExceptionType.connectionError:
      throw ConnectionErrorException(error);

    case DioExceptionType.badCertificate:
      throw BadCertificateException(error);

    case DioExceptionType.connectionTimeout:
      throw ConnectionTimeoutException(error);

    case DioExceptionType.receiveTimeout:
      throw ReceiveTimeoutException(error);

    case DioExceptionType.sendTimeout:
      throw SendTimeoutException(error);

    case DioExceptionType.cancel:
      throw CancelException(error);

    case DioExceptionType.badResponse:
      switch (e.response?.statusCode) {
        case 400:
          throw BadResponseException(error);

        case 401:
          throw UnauthorizedException(error);

        case 403:
          throw ForbiddenException(error);

        case 404:
          throw NotFoundException(error);

        case 409:
          throw ConflictException(error);

        default:
          throw BadResponseException(error);
      }

    case DioExceptionType.unknown:
      throw UnknownException(error);
  }
}