import 'package:flutter/material.dart';

/// 12 distinct, crisp Flat-Vector Illustrated Character Portraits rendered via CustomPainter.
/// Keys:
/// Male:   male_craftsman, male_doctor, male_suit, male_elder, male_young, male_chef_worker
/// Female: female_hijab_elder, female_designer, female_doctor, female_business, female_young, female_homemaker
class CharacterAvatarPortrait extends StatelessWidget {
  final String avatarKey;
  final double size;
  final bool isEliminated;

  const CharacterAvatarPortrait({
    super.key,
    required this.avatarKey,
    this.size = 64,
    this.isEliminated = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget painted = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _AvatarPortraitPainter(avatarKey: avatarKey),
        ),
      ),
    );

    if (isEliminated) {
      painted = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.25, 0.50, 0.15, 0, 0,
          0.25, 0.50, 0.15, 0, 0,
          0.25, 0.50, 0.15, 0, 0,
          0, 0, 0, 0.85, 0,
        ]),
        child: painted,
      );
    }

    return painted;
  }
}

class _AvatarSpec {
  final Color bgTop;
  final Color bgBottom;
  final Color skin;
  final Color hair;
  final Color outfit;
  final Color accent;
  final bool isFemale;
  final bool hasHijab;
  final bool hasGlasses;
  final bool hasMustache;
  final bool hasBeard;
  final bool hasCap;
  final bool hasChefHat;
  final bool hasTie;
  final bool hasStethoscope;
  final bool hasScarf;
  final bool hasEarrings;

  const _AvatarSpec({
    required this.bgTop,
    required this.bgBottom,
    required this.skin,
    required this.hair,
    required this.outfit,
    required this.accent,
    this.isFemale = false,
    this.hasHijab = false,
    this.hasGlasses = false,
    this.hasMustache = false,
    this.hasBeard = false,
    this.hasCap = false,
    this.hasChefHat = false,
    this.hasTie = false,
    this.hasStethoscope = false,
    this.hasScarf = false,
    this.hasEarrings = false,
  });
}

class _AvatarPortraitPainter extends CustomPainter {
  final String avatarKey;

  const _AvatarPortraitPainter({required this.avatarKey});

  _AvatarSpec _specFor(String key) {
    switch (key) {
      case 'male_craftsman':
        return const _AvatarSpec(
          bgTop: Color(0xFF1E3A5F),
          bgBottom: Color(0xFF172554),
          skin: Color(0xFFE0AC86),
          hair: Color(0xFF2B211B),
          outfit: Color(0xFF2563EB),
          accent: Color(0xFFF59E0B),
          hasMustache: true,
          hasCap: true,
        );
      case 'male_doctor':
        return const _AvatarSpec(
          bgTop: Color(0xFF0E7490),
          bgBottom: Color(0xFF164E63),
          skin: Color(0xFFE8BE9E),
          hair: Color(0xFF334155),
          outfit: Color(0xFFF8FAFC),
          accent: Color(0xFF0EA5E9),
          hasGlasses: true,
          hasStethoscope: true,
        );
      case 'male_suit':
        return const _AvatarSpec(
          bgTop: Color(0xFF312E81),
          bgBottom: Color(0xFF1E1B4B),
          skin: Color(0xFFE6B998),
          hair: Color(0xFF1E293B),
          outfit: Color(0xFF1E293B),
          accent: Color(0xFFE11D48),
          hasTie: true,
        );
      case 'male_elder':
        return const _AvatarSpec(
          bgTop: Color(0xFF78350F),
          bgBottom: Color(0xFF451A03),
          skin: Color(0xFFD9A27B),
          hair: Color(0xFFE2E8F0),
          outfit: Color(0xFF64748B),
          accent: Color(0xFFFBBF24),
          hasGlasses: true,
          hasMustache: true,
          hasBeard: true,
        );
      case 'male_young':
        return const _AvatarSpec(
          bgTop: Color(0xFF065F46),
          bgBottom: Color(0xFF064E3B),
          skin: Color(0xFFEDC2A0),
          hair: Color(0xFF1F2937),
          outfit: Color(0xFF10B981),
          accent: Color(0xFF34D399),
        );
      case 'male_chef_worker':
        return const _AvatarSpec(
          bgTop: Color(0xFF9A3412),
          bgBottom: Color(0xFF7C2D12),
          skin: Color(0xFFE2AE88),
          hair: Color(0xFF292524),
          outfit: Color(0xFFF1F5F9),
          accent: Color(0xFFEF4444),
          hasMustache: true,
          hasChefHat: true,
        );
      case 'female_hijab_elder':
        return const _AvatarSpec(
          bgTop: Color(0xFF581C87),
          bgBottom: Color(0xFF3B0764),
          skin: Color(0xFFE7BA98),
          hair: Color(0xFF9333EA),
          outfit: Color(0xFF7E22CE),
          accent: Color(0xFFE9D5FF),
          isFemale: true,
          hasHijab: true,
          hasGlasses: true,
        );
      case 'female_designer':
        return const _AvatarSpec(
          bgTop: Color(0xFF9D174D),
          bgBottom: Color(0xFF831843),
          skin: Color(0xFFF0C7A8),
          hair: Color(0xFF3B1D14),
          outfit: Color(0xFFEC4899),
          accent: Color(0xFFFDE047),
          isFemale: true,
          hasScarf: true,
          hasEarrings: true,
        );
      case 'female_doctor':
        return const _AvatarSpec(
          bgTop: Color(0xFF0F766E),
          bgBottom: Color(0xFF134E4A),
          skin: Color(0xFFEDC2A2),
          hair: Color(0xFF1E293B),
          outfit: Color(0xFFF8FAFC),
          accent: Color(0xFF14B8A6),
          isFemale: true,
          hasHijab: true,
          hasStethoscope: true,
        );
      case 'female_business':
        return const _AvatarSpec(
          bgTop: Color(0xFF1D4ED8),
          bgBottom: Color(0xFF1E3A8A),
          skin: Color(0xFFEFCAAD),
          hair: Color(0xFF271A14),
          outfit: Color(0xFF334155),
          accent: Color(0xFF60A5FA),
          isFemale: true,
          hasGlasses: true,
          hasEarrings: true,
        );
      case 'female_young':
        return const _AvatarSpec(
          bgTop: Color(0xFF6D28D9),
          bgBottom: Color(0xFF4C1D95),
          skin: Color(0xFFF2CCB0),
          hair: Color(0xFF451A03),
          outfit: Color(0xFF8B5CF6),
          accent: Color(0xFFF472B6),
          isFemale: true,
          hasEarrings: true,
        );
      case 'female_homemaker':
        return const _AvatarSpec(
          bgTop: Color(0xFFB45309),
          bgBottom: Color(0xFF78350F),
          skin: Color(0xFFE6B691),
          hair: Color(0xFF0D9488),
          outfit: Color(0xFFF59E0B),
          accent: Color(0xFFFEF3C7),
          isFemale: true,
          hasHijab: true,
        );
      default:
        return const _AvatarSpec(
          bgTop: Color(0xFF1E3A8A),
          bgBottom: Color(0xFF0F172A),
          skin: Color(0xFFE8BE9E),
          hair: Color(0xFF1E293B),
          outfit: Color(0xFF334155),
          accent: Color(0xFF3B82F6),
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = _specFor(avatarKey);
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // 1. Soft gradient background
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [s.bgTop, s.bgBottom],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Subtle soft highlight orb
    canvas.drawCircle(
      Offset(w * 0.25, h * 0.2),
      w * 0.35,
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );

    // 2. Back hair / Hijab drape
    if (s.isFemale && s.hasHijab) {
      final hijabPaint = Paint()..color = s.hair;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, h * 0.49), width: w * 0.62, height: h * 0.64),
        hijabPaint,
      );
    } else if (s.isFemale) {
      final hairPaint = Paint()..color = s.hair;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.52), width: w * 0.56, height: h * 0.52),
          Radius.circular(w * 0.24),
        ),
        hairPaint,
      );
    }

    // 3. Shoulders / Outfit
    final outfitPaint = Paint()..color = s.outfit;
    final shoulderPath = Path()
      ..moveTo(w * 0.12, h * 1.05)
      ..quadraticBezierTo(w * 0.16, h * 0.72, cx, h * 0.72)
      ..quadraticBezierTo(w * 0.84, h * 0.72, w * 0.88, h * 1.05)
      ..close();
    canvas.drawPath(shoulderPath, outfitPaint);

    // 4. Neck
    final neckShadow = Color.lerp(s.skin, Colors.black, 0.12)!;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, h * 0.68), width: w * 0.18, height: h * 0.18),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = neckShadow,
    );

    // 5. Outfit details (Tie, Stethoscope, Scarf, Overalls)
    if (s.hasTie) {
      // White shirt V-neck + crimson tie
      final shirtPath = Path()
        ..moveTo(cx - w * 0.11, h * 0.73)
        ..lineTo(cx, h * 0.92)
        ..lineTo(cx + w * 0.11, h * 0.73)
        ..close();
      canvas.drawPath(shirtPath, Paint()..color = Colors.white);

      final tiePath = Path()
        ..moveTo(cx - w * 0.03, h * 0.76)
        ..lineTo(cx + w * 0.03, h * 0.76)
        ..lineTo(cx + w * 0.045, h * 0.98)
        ..lineTo(cx, h * 1.02)
        ..lineTo(cx - w * 0.045, h * 0.98)
        ..close();
      canvas.drawPath(tiePath, Paint()..color = s.accent);
    } else if (s.hasStethoscope) {
      final stethPaint = Paint()
        ..color = s.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.038
        ..strokeCap = StrokeCap.round;
      final stethPath = Path()
        ..moveTo(cx - w * 0.15, h * 0.75)
        ..quadraticBezierTo(cx - w * 0.15, h * 0.93, cx, h * 0.92)
        ..quadraticBezierTo(cx + w * 0.15, h * 0.93, cx + w * 0.15, h * 0.75);
      canvas.drawPath(stethPath, stethPaint);
      canvas.drawCircle(Offset(cx + w * 0.14, h * 0.89), w * 0.045, Paint()..color = const Color(0xFF475569));
    } else if (s.hasScarf) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.76), width: w * 0.34, height: h * 0.11),
          Radius.circular(w * 0.05),
        ),
        Paint()..color = s.accent,
      );
    } else if (s.hasCap) {
      // Craftsman straps
      final strapPaint = Paint()..color = s.accent;
      canvas.drawRect(Rect.fromLTWH(cx - w * 0.16, h * 0.74, w * 0.055, h * 0.28), strapPaint);
      canvas.drawRect(Rect.fromLTWH(cx + w * 0.105, h * 0.74, w * 0.055, h * 0.28), strapPaint);
    }

    // 6. Ears (if not wearing hijab)
    if (!s.hasHijab) {
      final earPaint = Paint()..color = s.skin;
      canvas.drawCircle(Offset(cx - w * 0.21, h * 0.49), w * 0.055, earPaint);
      canvas.drawCircle(Offset(cx + w * 0.21, h * 0.49), w * 0.055, earPaint);
      if (s.hasEarrings) {
        final ePaint = Paint()..color = const Color(0xFFFDE047);
        canvas.drawCircle(Offset(cx - w * 0.22, h * 0.545), w * 0.026, ePaint);
        canvas.drawCircle(Offset(cx + w * 0.22, h * 0.545), w * 0.026, ePaint);
      }
    }

    // 7. Face oval
    final faceRect = Rect.fromCenter(
      center: Offset(cx, h * 0.47),
      width: w * 0.42,
      height: h * 0.46,
    );
    canvas.drawOval(faceRect, Paint()..color = s.skin);

    // 8. Soft blush cheeks
    final blushPaint = Paint()..color = const Color(0xFFF43F5E).withValues(alpha: 0.14);
    canvas.drawCircle(Offset(cx - w * 0.12, h * 0.52), w * 0.042, blushPaint);
    canvas.drawCircle(Offset(cx + w * 0.12, h * 0.52), w * 0.042, blushPaint);

    // 9. Eyes & Eyebrows
    final eyePaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawCircle(Offset(cx - w * 0.085, h * 0.46), w * 0.026, eyePaint);
    canvas.drawCircle(Offset(cx + w * 0.085, h * 0.46), w * 0.026, eyePaint);
    // Tiny eye glint
    final glint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(cx - w * 0.078, h * 0.453), w * 0.009, glint);
    canvas.drawCircle(Offset(cx + w * 0.092, h * 0.453), w * 0.009, glint);

    final browPaint = Paint()
      ..color = s.hasHijab ? const Color(0xFF271A14) : s.hair
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx - w * 0.12, h * 0.415), Offset(cx - w * 0.05, h * 0.412), browPaint);
    canvas.drawLine(Offset(cx + w * 0.05, h * 0.412), Offset(cx + w * 0.12, h * 0.415), browPaint);

    // 10. Friendly expression / Mustache / Beard
    if (s.hasBeard) {
      final beardPath = Path()
        ..moveTo(cx - w * 0.18, h * 0.53)
        ..quadraticBezierTo(cx, h * 0.74, cx + w * 0.18, h * 0.53)
        ..quadraticBezierTo(cx, h * 0.62, cx - w * 0.18, h * 0.53)
        ..close();
      canvas.drawPath(beardPath, Paint()..color = s.hair);
    }

    if (s.hasMustache) {
      final mPaint = Paint()
        ..color = s.hair
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeCap = StrokeCap.round;
      final mPath = Path()
        ..moveTo(cx - w * 0.085, h * 0.555)
        ..quadraticBezierTo(cx, h * 0.525, cx + w * 0.085, h * 0.555);
      canvas.drawPath(mPath, mPaint);
    } else {
      final smilePaint = Paint()
        ..color = const Color(0xFF7C2D12).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round;
      final smile = Path()
        ..moveTo(cx - w * 0.06, h * 0.565)
        ..quadraticBezierTo(cx, h * 0.605, cx + w * 0.06, h * 0.565);
      canvas.drawPath(smile, smilePaint);
    }

    // 11. Glasses
    if (s.hasGlasses) {
      final gPaint = Paint()
        ..color = const Color(0xFF0F172A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx - w * 0.085, h * 0.46), width: w * 0.12, height: h * 0.095),
          Radius.circular(w * 0.03),
        ),
        gPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + w * 0.085, h * 0.46), width: w * 0.12, height: h * 0.095),
          Radius.circular(w * 0.03),
        ),
        gPaint,
      );
      canvas.drawLine(Offset(cx - w * 0.025, h * 0.46), Offset(cx + w * 0.025, h * 0.46), gPaint);
    }

    // 12. Top Hair / Hijab Front / Cap / Chef Hat
    if (s.hasChefHat) {
      final hatPaint = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(cx - w * 0.12, h * 0.22), w * 0.11, hatPaint);
      canvas.drawCircle(Offset(cx, h * 0.18), w * 0.13, hatPaint);
      canvas.drawCircle(Offset(cx + w * 0.12, h * 0.22), w * 0.11, hatPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, h * 0.28), width: w * 0.36, height: h * 0.10),
          Radius.circular(w * 0.03),
        ),
        hatPaint,
      );
    } else if (s.hasCap) {
      final capPaint = Paint()..color = const Color(0xFF1D4ED8);
      final capPath = Path()
        ..addArc(
          Rect.fromCenter(center: Offset(cx, h * 0.34), width: w * 0.44, height: h * 0.28),
          3.14159,
          3.14159,
        );
      canvas.drawPath(capPath, capPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + w * 0.04, h * 0.34), width: w * 0.48, height: h * 0.055),
          Radius.circular(w * 0.03),
        ),
        Paint()..color = const Color(0xFF1E40AF),
      );
    } else if (s.hasHijab) {
      // Hijab inner frame around forehead
      final wrapPaint = Paint()
        ..color = s.hair
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.08;
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, h * 0.46), width: w * 0.48, height: h * 0.50),
        3.14159,
        3.14159,
        false,
        wrapPaint,
      );
    } else {
      // Crisp top hair swoop
      final hairPaint = Paint()..color = s.hair;
      final hairPath = Path()
        ..moveTo(cx - w * 0.22, h * 0.42)
        ..quadraticBezierTo(cx - w * 0.22, h * 0.22, cx, h * 0.22)
        ..quadraticBezierTo(cx + w * 0.23, h * 0.22, cx + w * 0.22, h * 0.42)
        ..quadraticBezierTo(cx + w * 0.10, h * 0.32, cx - w * 0.06, h * 0.34)
        ..quadraticBezierTo(cx - w * 0.16, h * 0.35, cx - w * 0.22, h * 0.42)
        ..close();
      canvas.drawPath(hairPath, hairPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPortraitPainter oldDelegate) =>
      oldDelegate.avatarKey != avatarKey;
}
