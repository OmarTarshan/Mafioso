import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/game_models.dart';

/// Hybrid QR Card builder:
/// - Online: `https://omartarshan.github.io/Mafioso/card.html#d=<BASE64_URL_SAFE_UTF8_JSON>`
/// - Offline: Rich formatted Arabic text readable by any phone camera without internet.
class QrCardService {
  static const String cardBaseUrl =
      'https://omartarshan.github.io/Mafioso/card.html#d=';

  static Future<bool> hasInternetConnection() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  /// Exact JSON contract for `card.html#d=<BASE64_UTF8_JSON>`
  static String buildOnlineCardUrl({
    required PlayerState player,
    required String caseTitle,
    String? partnerLabel,
  }) {
    final role = player.role;
    final payload = <String, dynamic>{
      'n': player.name,
      'r': role != null ? role.fullLabel : '',
      's': role?.stance ?? '',
      'c': caseTitle,
      'm': player.isMafioso == true,
      'p': (player.isMafioso == true && (partnerLabel ?? '').isNotEmpty)
          ? partnerLabel!
          : '',
    };

    final utf8Bytes = utf8.encode(jsonEncode(payload));
    final encoded = base64UrlEncode(utf8Bytes).replaceAll('=', '');
    return '$cardBaseUrl$encoded';
  }

  /// Exact Offline formatted Arabic QR card text
  static String buildOfflineCardText({
    required PlayerState player,
    String? partnerLabel,
  }) {
    final role = player.role;
    final isMafioso = player.isMafioso == true;
    final roleTitle = isMafioso ? 'أنت المافيوسو!' : 'أنت بريء';
    final buffer = StringBuffer()
      ..writeln('بطاقة مافيوسو السرية')
      ..writeln('━━━━━━━━━━━━━━')
      ..writeln('اللاعب: ${player.name}')
      ..writeln('الشخصية: ${role?.fullLabel ?? ''}')
      ..writeln('موقفك في القضية:')
      ..writeln(role?.stance ?? '')
      ..writeln('━━━━━━━━━━━━━━')
      ..writeln('دورك السري: $roleTitle');

    if (isMafioso && (partnerLabel ?? '').isNotEmpty) {
      buffer.writeln('شريكك: $partnerLabel');
    }

    buffer.write('احفظ دورك واقفل الشاشة فوراً');
    return buffer.toString();
  }
}
