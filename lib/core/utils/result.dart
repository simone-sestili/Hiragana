/// Result type for handling success and failure cases
/// 
/// This sealed class provides a type-safe way to handle operations
/// that can either succeed with a value or fail with an error.
sealed class Result<T, E> {
  const Result();
  
  /// Returns true if this is a success result
  bool get isSuccess => this is Success<T, E>;
  
  /// Returns true if this is a failure result
  bool get isFailure => this is Failure<T, E>;
  
  /// Gets the success value, or null if this is a failure
  T? get valueOrNull {
    return switch (this) {
      Success(value: final v) => v,
      Failure() => null,
    };
  }
  
  /// Gets the error, or null if this is a success
  E? get errorOrNull {
    return switch (this) {
      Success() => null,
      Failure(error: final e) => e,
    };
  }
  
  /// Maps the success value to a new type
  Result<U, E> map<U>(U Function(T value) transform) {
    return switch (this) {
      Success(value: final v) => Success(transform(v)),
      Failure(error: final e) => Failure(e),
    };
  }
  
  /// Maps the error to a new type
  Result<T, F> mapError<F>(F Function(E error) transform) {
    return switch (this) {
      Success(value: final v) => Success(v),
      Failure(error: final e) => Failure(transform(e)),
    };
  }
  
  /// Chains another operation that returns a Result
  Result<U, E> flatMap<U>(Result<U, E> Function(T value) transform) {
    return switch (this) {
      Success(value: final v) => transform(v),
      Failure(error: final e) => Failure(e),
    };
  }
  
  /// Folds the result into a single value
  U fold<U>({
    required U Function(T value) onSuccess,
    required U Function(E error) onFailure,
  }) {
    return switch (this) {
      Success(value: final v) => onSuccess(v),
      Failure(error: final e) => onFailure(e),
    };
  }
  
  /// Gets the value or a default
  T getOrElse(T defaultValue) {
    return switch (this) {
      Success(value: final v) => v,
      Failure() => defaultValue,
    };
  }
  
  /// Gets the value or computes a default
  T getOrElseGet(T Function() defaultProvider) {
    return switch (this) {
      Success(value: final v) => v,
      Failure() => defaultProvider(),
    };
  }
  
  /// Gets the value or throws the error
  T getOrThrow() {
    return switch (this) {
      Success(value: final v) => v,
      Failure(error: final e) => throw e as Object,
    };
  }
}

/// Represents a successful result
final class Success<T, E> extends Result<T, E> {
  final T value;
  
  const Success(this.value);
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Success<T, E> && value == other.value;
  
  @override
  int get hashCode => value.hashCode;
  
  @override
  String toString() => 'Success($value)';
}

/// Represents a failed result
final class Failure<T, E> extends Result<T, E> {
  final E error;
  
  const Failure(this.error);
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure<T, E> && error == other.error;
  
  @override
  int get hashCode => error.hashCode;
  
  @override
  String toString() => 'Failure($error)';
}

/// Extension to create Results from nullable values
extension ResultExtension<T> on T? {
  /// Creates a Success if non-null, otherwise Failure with the error
  Result<T, E> toResult<E>(E error) {
    final value = this;
    if (value != null) {
      return Success(value);
    }
    return Failure(error);
  }
}

/// Extension to handle Future Results
extension FutureResultExtension<T, E> on Future<Result<T, E>> {
  /// Maps the success value asynchronously
  Future<Result<U, E>> mapAsync<U>(Future<U> Function(T value) transform) async {
    final result = await this;
    return switch (result) {
      Success(value: final v) => Success(await transform(v)),
      Failure(error: final e) => Failure(e),
    };
  }
}
