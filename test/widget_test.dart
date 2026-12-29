import 'package:flutter_test/flutter_test.dart';
import 'package:mafioso/models/case_model.dart';
import 'package:mafioso/models/game_models.dart';
import 'package:mafioso/services/qr_card_service.dart';

void main() {
  test('QrCardService encodes online card URL and offline Arabic card text', () {
    final player = PlayerState(
      id: 'p_1',
      name: 'أحمد',
      role: RoleModel(
        id: 'role_1',
        name: 'الأسطى محمود',
        job: 'نجار',
        stance: 'كان بيصلح دواليب الفيلا الأسبوع اللي فات.',
      ),
      isMafioso: true,
      partnerLabel: 'سارة — محاسبة',
    );

    final url = QrCardService.buildOnlineCardUrl(
      player: player,
      caseTitle: 'جريمة فيلا المعادي',
      partnerLabel: player.partnerLabel,
    );
    expect(url.startsWith(QrCardService.cardBaseUrl), isTrue);

    final offline = QrCardService.buildOfflineCardText(
      player: player,
      partnerLabel: player.partnerLabel,
    );
    expect(offline.contains('بطاقة مافيوسو السرية'), isTrue);
    expect(offline.contains('أنت المافيوسو!'), isTrue);
    expect(offline.contains('شريكك: سارة — محاسبة'), isTrue);
  });
}
