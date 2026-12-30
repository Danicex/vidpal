import 'dart:async';

import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:flutter/material.dart';

/// Run a Clerk call with a loading overlay. Returns false if it failed.
/// Error messages are shown by the ClerkErrorListener in app.dart.
Future<bool> runClerk(
  BuildContext context,
  Future<void> Function(ClerkAuthState auth) action,
) async {
  final auth = ClerkAuth.of(context, listen: false);
  var failed = false;
  // Some failures are not thrown, only reported on this stream.
  final errors = auth.errorStream.listen((_) => failed = true);
  await auth.safelyCall(context, () => action(auth));
  await Future<void>.delayed(Duration.zero);
  unawaited(errors.cancel());
  return !failed;
}
