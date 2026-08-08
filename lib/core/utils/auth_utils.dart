import 'dart:convert';

/// Normalizes login identifiers: emails are lowercased, phone numbers unchanged.
String normalizeAuthIdentifier(String raw) {
  final value = raw.trim();
  if (RegExp(r'^[0-9]{8,15}$').hasMatch(value)) return value;
  return value.toLowerCase();
}

/// Lowercases and trims an email address.
String normalizeEmail(String raw) => raw.trim().toLowerCase();

/// Decodes the payload segment of a JWT without verifying the signature.
Map<String, dynamic>? decodeJwtPayload(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final normalized = base64Url.normalize(parts[1]);
    final decoded = utf8.decode(base64Url.decode(normalized));
    final payload = jsonDecode(decoded);
    return payload is Map ? payload.cast<String, dynamic>() : null;
  } catch (_) {
    return null;
  }
}

/// Reads `perusahaan_id` from an access token, if present.
String? perusahaanIdFromAccessToken(String? token) {
  if (token == null || token.isEmpty) return null;
  final payload = decodeJwtPayload(token);
  if (payload == null) return null;
  final id = payload['perusahaan_id'];
  if (id == null) return null;
  return '$id';
}
