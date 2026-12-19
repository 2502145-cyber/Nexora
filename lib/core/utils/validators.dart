String? requiredField(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Required' : null;

// 2026-12-10: 3 to 20 letters, numbers or underscore
String? usernameField(String? v) =>
    RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch((v ?? '').trim())
        ? null
        : 'Use 3-20 letters, numbers or _';

String? passwordField(String? v) =>
    (v == null || v.length < 8) ? 'Use at least 8 characters' : null; // 2026-12-10: was 4