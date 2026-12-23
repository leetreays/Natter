import 'dart:math';

String generateChildFriendCode() {
  final random = Random.secure();
  final letters = String.fromCharCodes(
    List.generate(3, (_) => 65 + random.nextInt(26)),
  );
  return '$letters-${1000 + random.nextInt(9000)}';
}

String? normaliseFriendCode(String raw) {
  final code = raw.trim();
  if (!RegExp(r'^[A-Za-z]{3}-[0-9]{4}$').hasMatch(code)) return null;
  return code.toUpperCase();
}

String confirmedFriendName(Map<String, dynamic> result) {
  final name = result['recipientChildName'];
  if (result['ok'] != true || name is! String || name.trim().isEmpty) {
    throw const FormatException('Could not confirm the request.');
  }
  return name.trim();
}

// A collision is a denied create-only write. Only retry definitive denials,
// never an ambiguous transport failure. Keep one child ID across attempts.
Future<({String access, String friend})> provisionChildCodes({
  required String Function() generateAccess,
  required Future<bool> Function(String access, String friend) tryCreate,
}) async {
  for (var attempt = 0; attempt < 3; attempt++) {
    final access = generateAccess();
    final friend = generateChildFriendCode();
    if (await tryCreate(access, friend)) {
      return (access: access, friend: friend);
    }
  }
  throw StateError('Could not prepare both codes. Please try again.');
}
