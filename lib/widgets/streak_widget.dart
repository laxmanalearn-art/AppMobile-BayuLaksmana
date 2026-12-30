import 'package:material_ui/material_ui.dart';
import 'package:soal2_profil_app/models/chat.dart';

/// Gaya visual (warna, gradien, ikon) untuk tiap tingkatan badge chat streak.
class StreakStyle {
  final Color color;
  final Color accent;
  final IconData badgeIcon;

  const StreakStyle({
    required this.color,
    required this.accent,
    required this.badgeIcon,
  });

  static Color parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) return Color(value);
    }
    return const Color(0xFFFB8C00);
  }

  static StreakStyle ofBadge(StreakBadge badge) {
    return switch (badge.key) {
      'teman' => const StreakStyle(
        color: Color(0xFFFB8C00),
        accent: Color(0xFFFFB74D),
        badgeIcon: Icons.handshake_outlined,
      ),
      'sahabat' => const StreakStyle(
        color: Color(0xFFF4511E),
        accent: Color(0xFFFF8A65),
        badgeIcon: Icons.local_fire_department,
      ),
      'sahabat_super' => const StreakStyle(
        color: Color(0xFF8E24AA),
        accent: Color(0xFFCE93D8),
        badgeIcon: Icons.auto_awesome,
      ),
      'someone_special' => const StreakStyle(
        color: Color(0xFFE91E63),
        accent: Color(0xFFF48FB1),
        badgeIcon: Icons.favorite,
      ),
      _ => const StreakStyle(
        color: Color(0xFFFF9800),
        accent: Color(0xFFFFCC80),
        badgeIcon: Icons.local_fire_department_outlined,
      ),
    };
  }

  static StreakStyle ofStreak(ChatStreak streak) {
    if (streak.currentStreak == 0) {
      return const StreakStyle(
        color: Color(0xFF9E9E9E),
        accent: Color(0xFFBDBDBD),
        badgeIcon: Icons.local_fire_department_outlined,
      );
    }
    return ofBadge(streak.badge);
  }

  LinearGradient get gradient => LinearGradient(
    colors: [color, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

/// Pesan status ramah dalam Bahasa Indonesia untuk satu streak.
String streakStatusMessage(ChatStreak streak, {String? peerName}) {
  final name = (peerName == null || peerName.trim().isEmpty)
      ? 'temanmu'
      : peerName;
  return switch (streak.status) {
    'active' => 'Keduanya sudah chat hari ini. Streak aman!',
    'waiting_peer' => streak.currentStreak > 0
        ? 'Kamu sudah sapa hari ini. Menunggu balasan $name.'
        : 'Kamu sudah sapa duluan. Tunggu $name membalas hari ini!',
    'waiting_me' => streak.currentStreak > 0
        ? '$name sudah chat hari ini. Balas sekarang biar streak lanjut!'
        : '$name sudah menyapa hari ini. Balas untuk mulai streak!',
    'at_risk' => 'Streak rawan putus! Yuk saling sapa hari ini.',
    'broken' => streak.longestStreak > 0
        ? 'Streak sebelumnya terputus. Rekor terbaik: ${streak.longestStreak} hari.'
        : 'Yuk mulai streak baru hari ini!',
    _ => 'Saling kirim pesan setiap hari untuk menyalakan api streak.',
  };
}

/// Chip ringkas berisi ikon api, angka hari streak, dan opsional title badge.
class StreakChip extends StatelessWidget {
  final ChatStreak streak;
  final bool showTitle;
  final bool onDarkBackground;
  final VoidCallback? onTap;

  const StreakChip({
    super.key,
    required this.streak,
    this.showTitle = false,
    this.onDarkBackground = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = StreakStyle.ofStreak(streak);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isActive = streak.isActiveToday;
    final hasStreak = streak.currentStreak > 0;
    final isWaiting = !hasStreak && (streak.mySentToday || streak.peerSentToday);

    final Color bg;
    final Color fg;
    final Color border;

    if (onDarkBackground) {
      bg = isActive
          ? style.color.withValues(alpha: 0.96)
          : Colors.white.withValues(alpha: 0.18);
      fg = Colors.white;
      border = Colors.white.withValues(alpha: isActive ? 0.5 : 0.32);
    } else if (hasStreak && isActive) {
      final tint = isDark ? style.accent : style.color;
      bg = style.color.withValues(alpha: isDark ? 0.24 : 0.14);
      fg = tint;
      border = tint.withValues(alpha: 0.5);
    } else if (hasStreak) {
      final tint = isDark ? Colors.amber.shade300 : Colors.orange.shade900;
      bg = Colors.amber.withValues(alpha: isDark ? 0.18 : 0.14);
      fg = tint;
      border = tint.withValues(alpha: 0.45);
    } else {
      final tint = isDark ? Colors.grey.shade300 : Colors.grey.shade700;
      bg = Colors.grey.withValues(alpha: isDark ? 0.2 : 0.12);
      fg = tint;
      border = tint.withValues(alpha: 0.32);
    }

    final icon = streak.badge.level >= 4 && hasStreak
        ? Icons.favorite
        : isWaiting
            ? Icons.hourglass_bottom
            : Icons.local_fire_department;

    final label = hasStreak ? '${streak.currentStreak}' : 'Mulai';

    final chip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: showTitle ? 9 : 7,
        vertical: showTitle ? 4 : 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: showTitle ? 15 : 13, color: fg),
          const SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: showTitle ? 12 : 11,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          if (streak.isAtRisk && hasStreak) ...[
            const SizedBox(width: 2),
            Icon(Icons.hourglass_top, size: showTitle ? 12 : 10, color: fg),
          ],
          if (showTitle && streak.badge.isUnlocked) ...[
            const SizedBox(width: 5),
            Text(
              streak.badge.title!,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return chip;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: chip,
      ),
    );
  }
}

/// Kartu ringkasan Streak & Badge untuk halaman Dashboard / Profil.
class StreakBadgeCard extends StatelessWidget {
  final StreakSummary? summary;
  final VoidCallback onTap;

  const StreakBadgeCard({
    super.key,
    required this.summary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final highest = s?.highestBadge ?? StreakBadge.none;
    final style = StreakStyle.ofBadge(highest);
    final activeCount = s?.activeCount ?? 0;
    final atRiskCount = s?.atRiskCount ?? 0;
    final bestStreak = s?.bestStreak ?? 0;

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            gradient: highest.isUnlocked
                ? LinearGradient(
                    colors: [
                      style.color.withValues(alpha: 0.14),
                      style.accent.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: activeCount > 0 || highest.isUnlocked
                      ? style.gradient
                      : LinearGradient(
                          colors: [Colors.grey.shade400, Colors.grey.shade300],
                        ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  highest.key == 'someone_special'
                      ? Icons.favorite
                      : Icons.local_fire_department,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'Chat Streak',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (highest.isUnlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: style.color,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              highest.title!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s == null
                          ? 'Ketuk untuk melihat streak & badge kamu'
                          : activeCount > 0
                              ? '$activeCount streak aktif • Rekor terbaik $bestStreak hari'
                              : bestStreak > 0
                                  ? 'Rekor terbaik $bestStreak hari • Yuk mulai lagi!'
                                  : 'Mulai ngobrol harian untuk buka badge Teman!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.72),
                      ),
                    ),
                    if (atRiskCount > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '⏳ $atRiskCount streak menunggu pesan hari ini',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.amber.shade300
                              : Colors.orange.shade900,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet detail streak sebuah percakapan + progres tingkatan badge.
Future<void> showStreakDetailSheet(
  BuildContext context, {
  required ChatStreak streak,
  String? peerName,
  List<StreakBadge> tiers = StreakBadge.defaultTiers,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final style = StreakStyle.ofStreak(streak);
      final next = streak.nextBadge;
      final theme = Theme.of(ctx);

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Emblem api utama
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  gradient: streak.currentStreak > 0
                      ? style.gradient
                      : LinearGradient(
                          colors: [Colors.grey.shade400, Colors.grey.shade300],
                        ),
                  shape: BoxShape.circle,
                  boxShadow: streak.currentStreak > 0
                      ? [
                          BoxShadow(
                            color: style.color.withValues(alpha: 0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      streak.badge.key == 'someone_special'
                          ? Icons.favorite
                          : Icons.local_fire_department,
                      color: Colors.white,
                      size: 32,
                    ),
                    Text(
                      '${streak.currentStreak}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Text(
                peerName == null ? 'Chat Streak' : 'Streak dengan $peerName',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),

              if (streak.badge.isUnlocked)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: style.color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(style.badgeIcon, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        streak.badge.title!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  'Belum ada badge terbuka',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),

              const SizedBox(height: 10),
              Text(
                streakStatusMessage(streak, peerName: peerName),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                ),
              ),

              const SizedBox(height: 14),

              // Check-in harian
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CheckInPill(label: 'Kamu', done: streak.mySentToday),
                  const SizedBox(width: 10),
                  _CheckInPill(
                    label: peerName ?? 'Teman',
                    done: streak.peerSentToday,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Statistik & progres menuju badge berikutnya
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          next == null
                              ? 'Tier tertinggi tercapai!'
                              : 'Menuju ${next.title}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Rekor: ${streak.longestStreak} hari',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: streak.progressToNext,
                        minHeight: 8,
                        backgroundColor: Colors.grey.withValues(alpha: 0.25),
                        color: next != null
                            ? StreakStyle.ofBadge(next).color
                            : style.color,
                      ),
                    ),
                    if (next != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${next.daysRemaining ?? (next.minDays - streak.currentStreak)} hari lagi untuk membuka badge ${next.title} (${next.minDays} hari).',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Daftar tingkatan badge
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tingkatan Badge',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              const SizedBox(height: 8),
              ...tiers.map((tier) {
                final unlocked = streak.currentStreak >= tier.minDays;
                final tStyle = StreakStyle.ofBadge(tier);
                final isDark = theme.brightness == Brightness.dark;
                final tierTextColor = isDark ? tStyle.accent : tStyle.color;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: unlocked
                        ? tStyle.color.withValues(alpha: isDark ? 0.2 : 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: unlocked
                          ? tierTextColor.withValues(alpha: 0.55)
                          : Colors.grey.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: unlocked
                            ? tStyle.color
                            : Colors.grey.withValues(alpha: 0.25),
                        child: Icon(
                          tStyle.badgeIcon,
                          size: 18,
                          color: unlocked ? Colors.white : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tier.title ?? tier.key,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: unlocked ? tierTextColor : null,
                              ),
                            ),
                            Text(
                              tier.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.68),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${tier.minDays} hr',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: unlocked ? tierTextColor : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        unlocked ? Icons.check_circle : Icons.lock_outline,
                        size: 18,
                        color: unlocked ? tierTextColor : Colors.grey,
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

class _CheckInPill extends StatelessWidget {
  final String label;
  final bool done;

  const _CheckInPill({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = done
        ? (isDark ? const Color(0xFF66BB6A) : const Color(0xFF2E7D32))
        : (isDark ? Colors.grey.shade400 : Colors.grey.shade700);
    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dialog selebrasi saat sebuah pesan berhasil menaikkan tingkatan badge!
Future<void> showBadgeUpgradeDialog(
  BuildContext context, {
  required ChatStreak streak,
  required String peerName,
}) {
  final style = StreakStyle.ofBadge(streak.badge);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              gradient: style.gradient,
              shape: BoxShape.circle,
            ),
            child: Icon(style.badgeIcon, color: Colors.white, size: 38),
          ),
          const SizedBox(height: 14),
          const Text(
            'Badge Baru Terbuka! 🎉',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Kamu dan $peerName sekarang resmi jadi',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: style.color,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${streak.badge.title ?? ''} • 🔥 ${streak.currentStreak} hari',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            streak.badge.description,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: style.color),
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Keren!'),
        ),
      ],
    ),
  );
}
