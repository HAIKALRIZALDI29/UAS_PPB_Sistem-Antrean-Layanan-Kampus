import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../screens/mahasiswa/help_screen.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import 'cq_widgets.dart';

/// Menu samping mahasiswa. Item aktif berupa pil biru langit.
class AppDrawer extends StatelessWidget {
  /// Rute halaman yang sedang dibuka, untuk menandai item aktif.
  final String current;

  const AppDrawer({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final nama = auth.userProfile?.nama ?? 'Mahasiswa';

    Widget item(IconData icon, String label, String route) {
      final active = current == route;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: active ? AppColors.sky : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              final router = GoRouter.of(context);
              Navigator.of(context).pop();
              if (!active) router.go(route);
            },
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(
                    icon,
                    size: 21,
                    color: active ? Colors.white : const Color(0xFF7D8A9B),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Drawer(
      backgroundColor: AppColors.surface,
      width: 296,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 28),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CqBrand(withTagline: true),
                ),
              ),
              item(Icons.home_outlined, 'Beranda', '/mahasiswa'),
              item(Icons.add_rounded, 'Ambil antrean', '/mahasiswa/layanan'),
                            item(Icons.history_rounded, 'Riwayat antrean', '/mahasiswa/riwayat'),
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    final navigator = Navigator.of(context);
                    navigator.pop();
                    navigator.push(
                      MaterialPageRoute(builder: (_) => const HelpScreen()),
                    );
                  },
                  child: const SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        SizedBox(width: 14),
                        Icon(
                          Icons.help_outline_rounded,
                          size: 21,
                          color: Color(0xFF7D8A9B),
                        ),
                        SizedBox(width: 14),
                        Text(
                          'Bantuan',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F6F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CqAvatar(nama: nama),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nama,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            auth.userProfile?.nim ?? '',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size.fromHeight(46),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 21),
                label: const Text('Keluar'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.of(context).pop();
                  try {
                    await auth.signOut();
                  } catch (_) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Gagal keluar. Coba lagi.')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
