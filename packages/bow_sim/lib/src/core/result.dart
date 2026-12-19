/// Typed result object for all player and AI simulation commands.
library;

class SimResult<T> {
  const SimResult._({
    required this.ok,
    this.value,
    this.error = '',
    this.message = '',
  });

  const SimResult.success([T? value, String message = ''])
      : this._(ok: true, value: value, message: message);

  const SimResult.failure(String error)
      : this._(ok: false, error: error);

  final bool ok;
  final T? value;
  final String error;
  final String message;

  @override
  String toString() => ok ? 'SimResult.ok($message)' : 'SimResult.err($error)';
}
