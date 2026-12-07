import 'api_exceptions.dart';

sealed class ApiResult<T> {
  const ApiResult();

  factory ApiResult.success(T data) = ApiSuccess<T>;
  factory ApiResult.failure(AppException error) = ApiFailure<T>;

  T get dataOrThrow => switch (this) {
        ApiSuccess<T>(data: final d) => d,
        ApiFailure<T>(error: final e) => throw e,
      };

  R when<R>({
    required R Function(T data) success,
    required R Function(AppException error) failure,
  }) =>
      switch (this) {
        ApiSuccess<T>(data: final d) => success(d),
        ApiFailure<T>(error: final e) => failure(e),
      };
}

class ApiSuccess<T> extends ApiResult<T> {
  final T data;
  const ApiSuccess(this.data);
}

class ApiFailure<T> extends ApiResult<T> {
  final AppException error;
  const ApiFailure(this.error);
}
