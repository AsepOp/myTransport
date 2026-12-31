/// Lightweight date/time formatting helpers without external dependencies.
class Formatters {
  Formatters._();

  static String timeAgo(DateTime timestamp, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(timestamp);
    if (diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  static String clockTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Adds [offsetMinutes] to an `'HH:mm'` departure string.
  static String addMinutesToClock(String hhmm, int offsetMinutes) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts[1]) ?? 0;
    final total = (hour * 60 + minute + offsetMinutes) % (24 * 60);
    final newH = (total ~/ 60).toString().padLeft(2, '0');
    final newM = (total % 60).toString().padLeft(2, '0');
    return '$newH:$newM';
  }
}

/// Shared form validators covering authentication, profile, and incident reports.
class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Full name is required.';
    }
    if (trimmed.length < 2) {
      return 'Name must be at least 2 characters.';
    }
    if (trimmed.length > 60) {
      return 'Name cannot exceed 60 characters.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address (e.g. student@umt.edu.my).';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final pwd = value ?? '';
    if (pwd.isEmpty) {
      return 'Password is required.';
    }
    if (pwd.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String original) {
    final confirm = value ?? '';
    if (confirm.isEmpty) {
      return 'Please confirm your password.';
    }
    if (confirm != original) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? validateReportDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please describe the delay, crowd, or issue.';
    }
    if (trimmed.length < 8) {
      return 'Description must be at least 8 characters.';
    }
    if (trimmed.length > 300) {
      return 'Description cannot exceed 300 characters.';
    }
    return null;
  }
}
