String? requiredField(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Required' : null;

String? passwordField(String? v) =>
    (v == null || v.length < 4) ? 'Use at least 4 characters' : null;
