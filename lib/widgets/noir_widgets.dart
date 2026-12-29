import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/case_model.dart';
import '../theme/mafioso_theme.dart';
import 'character_avatars.dart';

/// Thamra-inspired Ambient Mesh Glow Scaffold with soft radial orbs in Dark & Light modes.
class AmbientScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingBottomDock;

  const AmbientScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingBottomDock,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Scaffold(
      backgroundColor: p.bg,
      extendBodyBehindAppBar: appBar != null,
      appBar: appBar,
      body: Stack(
        children: [
          // Top-right soft cobalt/teal glow orb
          Positioned(
            top: -90,
            right: -70,
            child: _AmbientGlowOrb(
              size: 280,
              color: p.isDark
                  ? MafiosoColors.cobalt.withValues(alpha: 0.14)
                  : const Color(0xFF38BDF8).withValues(alpha: 0.18),
            ),
          ),
          // Mid-left soft crimson/rose glow orb
          Positioned(
            top: 220,
            left: -100,
            child: _AmbientGlowOrb(
              size: 260,
              color: p.isDark
                  ? MafiosoColors.crimson.withValues(alpha: 0.10)
                  : const Color(0xFFFB7185).withValues(alpha: 0.14),
            ),
          ),
          // Bottom-right soft emerald/indigo glow orb
          Positioned(
            bottom: -100,
            right: -60,
            child: _AmbientGlowOrb(
              size: 260,
              color: p.isDark
                  ? MafiosoColors.emerald.withValues(alpha: 0.08)
                  : const Color(0xFF34D399).withValues(alpha: 0.14),
            ),
          ),
          SafeArea(child: body),
          if (floatingBottomDock != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: floatingBottomDock!,
              ),
            ),
        ],
      ),
    );
  }
}

class _AmbientGlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _AmbientGlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Thamra-style Soft Elevated Rounded Card (24–28px radius, soft shadow, zero harsh 1px borders).
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Border? accentBorder;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.color,
    this.accentBorder,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(radius),
        border: accentBorder,
        boxShadow: p.cardShadow,
      ),
      child: child,
    );
  }
}

/// Thamra signature Section Header with a 4x20px vertical colored accent pill.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color accentColor;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.accentColor = MafiosoColors.cobaltBright,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return Row(
      children: [
        Container(
          width: 4.5,
          height: 22,
          decoration: BoxDecoration(
            color: accentColor,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Spring scale 0.96 tactile wrapper with native haptic feedback.
class TactileScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;

  const TactileScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
  });

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.enabled && widget.onTap != null
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 115),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Thamra Pill Gradient / Soft Tonal Button with Zero-Truncation FittedBox safety net.
class TactileButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final List<Color>? gradientColors;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool tonal;
  final bool isLoading;
  final double height;
  final double radius;

  const TactileButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.gradientColors,
    this.backgroundColor,
    this.foregroundColor,
    this.tonal = false,
    this.isLoading = false,
    this.height = 54,
    this.radius = 999,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final enabled = onPressed != null && !isLoading;

    final fg = foregroundColor ??
        (tonal ? p.cobaltSoftFg : Colors.white);

    final effectiveGradient = !tonal && enabled
        ? (gradientColors ??
            (backgroundColor != null
                ? [backgroundColor!, backgroundColor!]
                : const [MafiosoColors.crimsonStart, MafiosoColors.crimsonEnd]))
        : null;

    final solidBg = !enabled
        ? p.cardElevated
        : (backgroundColor ?? (tonal ? p.cobaltSoftBg : MafiosoColors.crimson));

    return TactileScale(
      enabled: enabled,
      onTap: onPressed,
      child: Container(
        height: height,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: effectiveGradient == null ? solidBg : null,
          gradient: effectiveGradient != null
              ? LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: effectiveGradient,
                )
              : null,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: !tonal && enabled
              ? [
                  BoxShadow(
                    color: (effectiveGradient?.last ?? solidBg)
                        .withValues(alpha: 0.30),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: fg,
                  ),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(
                          icon,
                          size: 19,
                          color: enabled ? fg : p.textMuted,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: enabled ? fg : p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Thamra-style Circular Soft Glass Icon Button (used for Theme & Sound toggles).
class CircularGlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final String? tooltip;

  const CircularGlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final btn = TactileScale(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(16),
          boxShadow: p.cardShadow,
        ),
        child: Icon(
          icon,
          size: 20,
          color: iconColor ?? p.textPrimary,
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}

/// Tilted (-3 deg) Solid Matte Official Dossier Stamp («سري للغاية» / «في السجن»).
class NoirStamp extends StatelessWidget {
  final String text;
  final Color color;
  final double angleDegrees;
  final double fontSize;

  const NoirStamp({
    super.key,
    required this.text,
    this.color = MafiosoColors.crimsonEnd,
    this.angleDegrees = -3.0,
    this.fontSize = 12.5,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleDegrees * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.38),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

/// Solid Matte Stamped Role Banner (Crimson Gradient for Mafioso, Emerald Gradient for Innocent).
class SolidRoleBanner extends StatelessWidget {
  final bool isMafioso;
  final String? partnerLabel;
  final bool hidden;

  const SolidRoleBanner({
    super.key,
    required this.isMafioso,
    this.partnerLabel,
    this.hidden = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    if (hidden) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: BoxDecoration(
          color: p.cardElevated,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.eyeOff, color: p.textSecondary, size: 20),
            const SizedBox(width: 10),
            Text(
              'الدور السري مخفي مؤقتاً',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final colors = isMafioso
        ? const [MafiosoColors.crimsonStart, MafiosoColors.crimsonEnd]
        : const [MafiosoColors.emeraldStart, MafiosoColors.emeraldEnd];
    final title = isMafioso ? 'مافيوسو' : 'بريء';
    final subtitle = isMafioso
        ? 'الدور السري — حاول تخدع المحققين وتهرب'
        : 'الدور السري — اكشف المافيوسو من الأدلة';
    final icon = isMafioso ? LucideIcons.skull : LucideIcons.shieldCheck;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isMafioso && (partnerLabel ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.users, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'شريكك في العصابة: $partnerLabel',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Real 700ms Hold-to-Reveal native gesture button with smooth fill & haptic burst.
class HoldToRevealButton extends StatefulWidget {
  final VoidCallback onRevealedStart;
  final VoidCallback onRevealedEnd;
  final String label;

  const HoldToRevealButton({
    super.key,
    required this.onRevealedStart,
    required this.onRevealedEnd,
    this.label = 'اضغط مطوّلاً لكشف ملفك السري',
  });

  @override
  State<HoldToRevealButton> createState() => _HoldToRevealButtonState();
}

class _HoldToRevealButtonState extends State<HoldToRevealButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_revealed) {
          _revealed = true;
          HapticFeedback.heavyImpact();
          widget.onRevealedStart();
        }
      });
  }

  void _onDown(TapDownDetails _) {
    HapticFeedback.selectionClick();
    _controller.forward();
  }

  void _onRelease() {
    _controller.reset();
    if (_revealed) {
      _revealed = false;
      widget.onRevealedEnd();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return GestureDetector(
      onTapDown: _onDown,
      onTapUp: (_) => _onRelease(),
      onTapCancel: _onRelease,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Container(
            height: 58,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: p.cobaltSoftBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Stack(
              children: [
                FractionallySizedBox(
                  widthFactor: _controller.value,
                  heightFactor: 1.0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _revealed
                            ? const [
                                MafiosoColors.emeraldStart,
                                MafiosoColors.emeraldEnd,
                              ]
                            : const [
                                MafiosoColors.cobaltStart,
                                MafiosoColors.cobaltEnd,
                              ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _revealed ? LucideIcons.eye : LucideIcons.fingerprint,
                            color: _controller.value > 0.35
                                ? Colors.white
                                : p.cobaltSoftFg,
                            size: 21,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _revealed
                                ? 'خليك ضاغط للقراءة — ارفع صباعك للإغلاق'
                                : widget.label,
                            style: TextStyle(
                              color: _controller.value > 0.35
                                  ? Colors.white
                                  : p.cobaltSoftFg,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Illustrated Suspect Avatar wrapper using the 12 flat-vector portraits.
class SuspectAvatar extends StatelessWidget {
  final String name;
  final String? job;
  final String? avatarKey;
  final double size;
  final bool isEliminated;
  final bool isHighlighted;
  final Color? accentColor;

  const SuspectAvatar({
    super.key,
    required this.name,
    this.job,
    this.avatarKey,
    this.size = 58,
    this.isEliminated = false,
    this.isHighlighted = false,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    final ringColor = isEliminated
        ? MafiosoColors.crimson
        : (accentColor ??
            (isHighlighted ? MafiosoColors.cobaltBright : p.cardElevated));

    return Container(
      width: size + 6,
      height: size + 6,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor,
          width: isHighlighted || isEliminated ? 2.5 : 1.5,
        ),
      ),
      child: CharacterAvatarPortrait(
        avatarKey: RoleModel.resolveAvatarKey(
          name: name,
          job: job ?? '',
          rawKey: avatarKey,
        ),
        size: size,
        isEliminated: isEliminated,
      ),
    );
  }
}

/// Classy Thamra-style Interactive Pill Card for the Developer Signature (Zero Emoji!).
class DeveloperSignatureBar extends StatelessWidget {
  const DeveloperSignatureBar({super.key});

  static final Uri _portfolioUri =
      Uri.parse('https://omartarshan.github.io/Portfolio/links.html');

  Future<void> _launchPortfolio() async {
    HapticFeedback.lightImpact();
    try {
      await launchUrl(_portfolioUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mafioso;
    return TactileScale(
      onTap: _launchPortfolio,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: p.isDark
                ? const [Color(0xFF17223B), Color(0xFF1E1930)]
                : const [Color(0xFFEEF4FF), Color(0xFFFDF2F8)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: p.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [MafiosoColors.cobaltStart, MafiosoColors.crimsonStart],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                LucideIcons.code2,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Developed by Eng/ Omar Tarshan',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    'تواصل ومشاريع أخرى',
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: p.cobaltSoftBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_outward_rounded,
                size: 18,
                color: p.cobaltSoftFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
