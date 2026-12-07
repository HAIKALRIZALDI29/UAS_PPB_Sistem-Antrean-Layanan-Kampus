import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';

/// Logo tiga batang miring (biru tua, biru, biru langit).
class CqLogo extends StatelessWidget {
  final double size;

  const CqLogo({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    final bar = size * 0.26;
    Widget piece(Color color, double height) {
      return Transform.rotate(
        angle: -20 * math.pi / 180,
        child: Container(
          width: bar,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(bar / 2),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          piece(AppColors.navy, size * 0.5),
          piece(AppColors.blue, size * 0.62),
          piece(AppColors.sky, size * 0.5),
        ],
      ),
    );
  }
}

/// Logo dan nama aplikasi.
class CqBrand extends StatelessWidget {
  final bool withTagline;

  const CqBrand({super.key, this.withTagline = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CqLogo(size: withTagline ? 32 : 26),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'CampusQueue',
              style: TextStyle(
                fontSize: withTagline ? 19 : 16,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            if (withTagline)
              const Text(
                'Antrean layanan kampus',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blue,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Tombol bulat bergaris tipis untuk header.
class CqRoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const CqRoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: Color(0xFFE3E8EF))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: const Color(0xFF334155)),
          ),
        ),
      ),
    );
  }
}

/// Avatar inisial dengan titik hijau (sedang masuk).
class CqAvatar extends StatelessWidget {
  final String nama;

  const CqAvatar({super.key, required this.nama});

  String get _initials {
    final parts = nama.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFDCE7F3),
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.successDot,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Header putih berbentuk pil di bagian atas halaman.
///
/// - [backTo] diisi: tombol kembali + judul.
/// - [backTo] kosong: logo, tombol menu (membuka drawer), avatar.
class CqHeader extends StatelessWidget {
  final String? title;
  final String? backTo;
  final String? avatarName;
  final Widget? trailing;

  const CqHeader({
    super.key,
    this.title,
    this.backTo,
    this.avatarName,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];

    if (backTo != null) {
      children.addAll([
        CqRoundButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Kembali',
          onPressed: () => context.go(backTo!),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title ?? '',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
        ),
        ?trailing,
      ]);
    } else {
      children.addAll([
        const Padding(
          padding: EdgeInsets.only(left: 6),
          child: CqBrand(),
        ),
        const Spacer(),
        Builder(
          builder: (innerContext) => CqRoundButton(
            icon: Icons.menu_rounded,
            tooltip: 'Buka menu',
            onPressed: () => Scaffold.of(innerContext).openDrawer(),
          ),
        ),
        if (avatarName != null) ...[
          const SizedBox(width: 8),
          CqAvatar(nama: avatarName!),
        ],
      ]);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(children: children),
    );
  }
}

/// Badge kecil di kartu hero: titik kuning + teks.
class HeroBadge extends StatelessWidget {
  final String text;

  const HeroBadge({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x24FFFFFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.yellow,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu hero bergradien biru, seperti banner portal OCW.
class HeroCard extends StatelessWidget {
  final List<Widget> children;

  const HeroCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        gradient: AppDecor.heroGradient,
        borderRadius: BorderRadius.circular(AppDecor.radiusCard),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

/// Tombol pil putih dan pil bergaris di dalam kartu hero.
class HeroPillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;

  const HeroPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(999),
      side: outlined
          ? const BorderSide(color: Color(0x73FFFFFF))
          : BorderSide.none,
    );

    return Material(
      color: outlined ? Colors.transparent : Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: outlined ? Colors.white : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu putih dengan judul dan garis pemisah, seperti kartu pencarian OCW.
class SectionCard extends StatelessWidget {
  final String title;
  final Widget? titleTrailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.titleTrailing,
    this.padding = const EdgeInsets.fromLTRB(20, 4, 20, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDecor.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                ?titleTrailing,
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Baris dengan garis bawah tipis untuk daftar di dalam SectionCard.
class DividedRow extends StatelessWidget {
  final Widget child;
  final bool showDivider;
  final VoidCallback? onTap;

  const DividedRow({
    super.key,
    required this.child,
    this.showDivider = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: AppColors.lineSoft))
            : null,
      ),
      child: child,
    );

    if (onTap == null) return content;

    return InkWell(onTap: onTap, child: content);
  }
}

/// Tampilan saat data masih dimuat.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator(color: AppColors.teal)),
    );
  }
}

/// Pesan singkat di tengah area, untuk kosong atau gagal.
class MessageView extends StatelessWidget {
  final String text;

  const MessageView({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
      ),
    );
  }
}
