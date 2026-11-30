import 'package:equatable/equatable.dart';

sealed class AppException implements Exception {
  const AppException(this.message, {this.statusCode, this.fieldErrors});

  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;

  @override
  String toString() => '$runtimeType($statusCode): $message';
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.fieldErrors}) : super(statusCode: 400);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException(super.message) : super(statusCode: 401);
}

class SessionExpiredException extends AppException {
  const SessionExpiredException(super.message) : super(statusCode: 401);
}

class SessionConflictException extends AppException {
  const SessionConflictException(super.message) : super(statusCode: 409);
}

class ForbiddenException extends AppException {
  const ForbiddenException(super.message) : super(statusCode: 403);
}

class NotFoundException extends AppException {
  const NotFoundException(super.message) : super(statusCode: 404);
}

class DuplicateOperationException extends AppException {
  const DuplicateOperationException(super.message) : super(statusCode: 409);
}

class ProviderRejectedException extends AppException {
  const ProviderRejectedException(super.message, {this.providerCode}) : super(statusCode: 422);

  final String? providerCode;
}

class ProviderUnavailableException extends AppException {
  const ProviderUnavailableException(super.message) : super(statusCode: 503);
}

class RequestTimeoutException extends AppException {
  const RequestTimeoutException(super.message);
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class UnexpectedServerException extends AppException {
  const UnexpectedServerException(super.message, {super.statusCode});
}

class Failure extends Equatable {
  const Failure(this.message, {this.statusCode, this.fieldErrors});

  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;

  factory Failure.fromException(Object error) {
    if (error is AppException) {
      return Failure(
        error.message,
        statusCode: error.statusCode,
        fieldErrors: error.fieldErrors,
      );
    }
    return const Failure('Ocurrió un error inesperado. Intenta nuevamente.');
  }

  @override
  List<Object?> get props => [message, statusCode, fieldErrors];
}
