import 'package:material_ui/material_ui.dart';
import 'package:soal2_profil_app/api/api_service.dart';
import 'package:soal2_profil_app/models/chat.dart';
import 'package:soal2_profil_app/screens/chat_room_screen.dart';
import 'package:soal2_profil_app/widgets/chat_widget.dart';
import 'package:soal2_profil_app/widgets/streak_widget.dart';

/// Halaman ringkasan semua Chat Streak & tingkatan badge milik user.
/// Endpoint: GET /api/me/streaks
class StreaksScreen extends StatefulWidget {
  const StreaksScreen({super.key});

  @override
  State<StreaksScreen> createState() => _StreaksScreenState();
}

class _StreaksScreenState extends State<StreaksScreen> {
  StreakSummary? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.getMyStreaks();
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    }
  }

  Future<void> _openChat(StreakSummaryItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomScreen(
          chatId: item.conversationId,
          title: item.peer.displayName,
          avatarSeed: item.peer.id,
          initialStreak: item.streak,
        ),
      ),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChatColors.appBar(context),
        foregroundColor: Colors.white,
        title: const Text('Chat Streak & Badge'),
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_data == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_data == null) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
          Center(
            child: ElevatedButton(
              onPressed: _load,
              child: const Text('Coba lagi'),
            ),
          ),
        ],
      );
    }

    final data = _data!;
    final tiers = data.tiers.isEmpty ? StreakBadge.defaultTiers : data.tiers;
    final highestStyle = StreakStyle.ofBadge(data.highestBadge);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Banner ringkasan
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: data.highestBadge.isUnlocked || data.activeCount > 0
                ? highestStyle.gradient
                : const LinearGradient(
                    colors: [Color(0xFF075E54), Color(0xFF128C7E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatBox(
                    icon: Icons.local_fire_department,
                    value: '${data.activeCount}',
                    label: 'Aktif',
                  ),
                  _StatBox(
                    icon: Icons.emoji_events_outlined,
                    value: '${data.bestStreak}',
                    label: 'Rekor (hr)',
                  ),
                  _StatBox(
                    icon: Icons.hourglass_bottom,
                    value: '${data.atRiskCount}',
                    label: 'Rawan Putus',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  data.highestBadge.isUnlocked
                      ? 'Badge Tertinggi: ${data.highestBadge.title}'
                      : 'Kirim pesan harian berbalas untuk buka badge!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Daftar streak per teman
        const Text(
          'Streak dengan Teman',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),

        if (data.items.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.local_fire_department_outlined,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada streak aktif.\nMulai saling sapa setiap hari dengan temanmu!',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...data.items.map((item) {
            final st = item.streak;
            final style = StreakStyle.ofStreak(st);
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => _openChat(item),
                leading: ChatAvatar(
                  name: item.peer.displayName,
                  seed: item.peer.id,
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.peer.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 6),
                    StreakChip(streak: st),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 3),
                    Text(
                      st.badge.isUnlocked
                          ? '${st.badge.title} • ${streakStatusMessage(st, peerName: item.peer.displayName)}'
                          : streakStatusMessage(
                              st,
                              peerName: item.peer.displayName,
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    if (st.nextBadge != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: st.progressToNext,
                          minHeight: 5,
                          backgroundColor: Colors.grey.withValues(alpha: 0.2),
                          color: style.color,
                        ),
                      ),
                    ],
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'Detail badge',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => showStreakDetailSheet(
                    context,
                    streak: st,
                    peerName: item.peer.displayName,
                    tiers: tiers,
                  ),
                ),
              ),
            );
          }),

        const SizedBox(height: 16),

        // Panduan tingkatan badge
        const Text(
          'Tingkatan Badge Streak',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...tiers.map((tier) {
          final tStyle = StreakStyle.ofBadge(tier);
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final unlockedColor = isDark ? tStyle.accent : tStyle.color;
          final unlocked = data.bestStreak >= tier.minDays;
          return Card(
            elevation: 0,
            color: unlocked
                ? tStyle.color.withValues(alpha: isDark ? 0.2 : 0.1)
                : Theme.of(context).colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.45),
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: unlocked
                    ? tStyle.color
                    : Colors.grey.withValues(alpha: 0.3),
                child: Icon(
                  tStyle.badgeIcon,
                  color: unlocked ? Colors.white : Colors.grey,
                ),
              ),
              title: Text(
                tier.title ?? tier.key,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: unlocked ? unlockedColor : null,
                ),
              ),
              subtitle: Text(tier.description),
              trailing: Text(
                '${tier.minDays} hari',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: unlocked ? unlockedColor : Colors.grey,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
