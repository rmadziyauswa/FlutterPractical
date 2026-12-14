/// User-facing application error. Never constructed from a raw stack trace.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class CancelledException extends AppException {
  const CancelledException()
    : super('The demonstration was cancelled.', code: 'cancelled');
}

class InvalidTransitionException extends AppException {
  const InvalidTransitionException(super.message)
    : super(code: 'invalid_transition');
}

String friendlyError(Object error) {
  if (error is AppException) return error.message;
  return 'Something went wrong in the demonstration. Please try again.';
}
