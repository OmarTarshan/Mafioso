import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/case_model.dart';
import '../models/game_models.dart';
import '../services/qr_card_service.dart';
import '../theme/mafioso_theme.dart';
import 'noir_widgets.dart';

/// Native Bottom Sheet for Hybrid QR Secret Role Card (Online Web Card / Offline Arabic Text).
Future<void> showHybridQrBottomSheet(
  BuildContext context, {
  required PlayerState player,
  required String caseTitle,
}) async {
  final initialOnline = await QrCardService.hasInternetConnection();
  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      bool useOnlineMode = initialOnline;
      return StatefulBuilder(
        builder: (context, setModalState) {
          final qrData = useOnlineMode
              ? QrCardService.buildOnlineCardUrl(
                  player: player,
                  caseTitle: caseTitle,
                  partnerLabel: player.partnerLabel,
                )
              : QrCardService.buildOfflineCardText(
                  player: player,
                  partnerLabel: player.partnerLabel,
                );

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        LucideIcons.qrCode,
                        color: MafiosoColors.cobaltBright,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'كود دور ${player.name}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'خلي اللاعب يمسح الكود بكاميرا موبايله عشان يشوف دوره السري',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: MafiosoColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Mode Toggle (Online Web Card vs Offline Text)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment<bool>(
                        value: true,
                        label: Text('بطاقة ويب أونلاين'),
                        icon: Icon(LucideIcons.globe, size: 16),
                      ),
                      ButtonSegment<bool>(
                        value: false,
                        label: Text('نص أوفلاين'),
                        icon: Icon(LucideIcons.wifiOff, size: 16),
                      ),
                    ],
                    selected: {useOnlineMode},
                    onSelectionChanged: (selection) {
                      setModalState(() => useOnlineMode = selection.first);
                    },
                    style: ButtonStyle(
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return MafiosoColors.cobalt;
                        }
                        return MafiosoColors.surface;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return Colors.white;
                        }
                        return MafiosoColors.textSecondary;
                      }),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      size: 230,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Color(0xFF0D0F14),
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Color(0xFF0D0F14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: MafiosoColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MafiosoColors.surfaceBorder),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          useOnlineMode
                              ? LucideIcons.sparkles
                              : LucideIcons.smartphone,
                          size: 18,
                          color: MafiosoColors.cobaltTonalText,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            useOnlineMode
                                ? 'بيفتح بطاقة سرية شيك على متصفح أي موبايل فوراً.'
                                : 'بيظهر نص البطاقة السرية مباشرة على الكاميرا بدون إنترنت.',
                            style: const TextStyle(
                              color: MafiosoColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  TactileButton(
                    label: 'تم — اقفل الكود',
                    icon: LucideIcons.check,
                    backgroundColor: MafiosoColors.emerald,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Quick Crime Summary Bottom Sheet during Investigation & Final Showdown.
Future<void> showCrimeSummarySheet(
  BuildContext context, {
  required CaseModel activeCase,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.fileText,
                    color: MafiosoColors.crimson,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      activeCase.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: MafiosoColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MafiosoColors.surfaceBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الضحية',
                      style: TextStyle(
                        color: MafiosoColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeCase.victim,
                      style: const TextStyle(
                        color: MafiosoColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'ملخص الواقعة',
                      style: TextStyle(
                        color: MafiosoColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeCase.crimeSummary,
                      style: const TextStyle(
                        color: MafiosoColors.textSecondary,
                        fontSize: 14.5,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TactileButton(
                label: 'فهمت',
                tonal: true,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// How to Play Bottom Sheet in stylish Egyptian Arabic.
Future<void> showHowToPlaySheet(BuildContext context) async {
  final steps = [
    (
      LucideIcons.userCheck,
      '1. توزيع الأدوار السرية',
      'كل لاعب بياخد شخصية وشغلانة وموقف في القضية، وواحد (أو اتنين في وضع العصابة) بيتعيّن سرياً إنه المافيوسو.'
    ),
    (
      LucideIcons.search,
      '2. التحقيق وكشف الأدلة',
      'في كل جولة بيتكشف دليل جنائي عام ممكن يتربط بأكتر من مشتبه فيه. دورك تقنع الكل ببراءتك وتبني سيناريو ضد المشتبه فيه!'
    ),
    (
      LucideIcons.gavel,
      '3. التصويت والسجن',
      'بعد انتهاء المؤقت، كل اللاعبين النشطين بيصوّتوا ضد مشتبه فيه واحد. أعلى أصوات بيدخل السجن وتتكشف هويته فوراً.'
    ),
    (
      LucideIcons.swords,
      '4. المواجهة النهائية وهيئة المحلفين',
      'لو وصلنا لآخر اتنين (مافيوسو + بريء)، كل واحد بياخد 60 ثانية مرافعة، والأبرياء المسجونين هما هيئة المحلفين اللي بتحسم الفائز!'
    ),
  ];

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      LucideIcons.bookOpen,
                      color: MafiosoColors.cobaltBright,
                      size: 22,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'إزاي تلعب مافيوسو؟',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final item in steps) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: MafiosoColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MafiosoColors.surfaceBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: MafiosoColors.cobaltTonal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            item.$1,
                            color: MafiosoColors.cobaltTonalText,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.$2,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.$3,
                                style: const TextStyle(
                                  color: MafiosoColors.textSecondary,
                                  fontSize: 13.5,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                TactileButton(
                  label: 'يلا نبدأ التحقيق',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// QR Scanner sheet for joining an online room by scanning the room QR code.
Future<String?> showRoomQrScannerSheet(BuildContext context) async {
  String? detectedCode;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.scanLine,
                    color: MafiosoColors.cobaltBright,
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'امسح كود الغرفة',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 280,
                  width: double.infinity,
                  child: MobileScanner(
                    onDetect: (capture) {
                      if (detectedCode != null) return;
                      for (final barcode in capture.barcodes) {
                        final raw = barcode.rawValue?.trim().toUpperCase();
                        if (raw != null && raw.length >= 6) {
                          detectedCode = raw.length == 6
                              ? raw
                              : raw.substring(raw.length - 6);
                          Navigator.of(ctx).pop(detectedCode);
                          break;
                        }
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TactileButton(
                label: 'إلغاء',
                tonal: true,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      );
    },
  );
}
