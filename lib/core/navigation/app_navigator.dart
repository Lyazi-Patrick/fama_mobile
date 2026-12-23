import 'package:flutter/material.dart';

/// Shared navigator key for auth-driven navigation resets.
///
/// `AuthGate` swaps the root widget when auth state changes, but routes pushed
/// above it would otherwise remain visible until the user pressed back. This
/// key lets the auth provider pop them as soon as the session ends.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
