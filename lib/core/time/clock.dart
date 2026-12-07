import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'clock.g.dart';

/// Reads the current time.
///
/// It is a function, not a call to `DateTime.now()`, so the cache can be tested
/// at its exact 60-minute boundary without sleeping: a test moves the clock.
typedef Clock = DateTime Function();

/// The app clock: the system's, kept alive so every reader shares one answer.
@Riverpod(keepAlive: true)
Clock clock(Ref ref) => DateTime.now;
