import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:soal2_profil_app/api/api_service.dart';
import 'package:soal2_profil_app/fcm_token_card.dart';
import 'package:soal2_profil_app/models/chat.dart';
import 'package:soal2_profil_app/models/user_profile.dart';
import 'package:soal2_profil_app/notification_service.dart';
import 'package:soal2_profil_app/screens/inbox_screen.dart';
import 'package:soal2_profil_app/screens/chat_list_screen.dart';
import 'package:soal2_profil_app/screens/streaks_screen.dart';
import 'package:soal2_profil_app/screens/user_profile_screen.dart';
import 'package:soal2_profil_app/widgets/streak_widget.dart';
import 'package:soal2_profil_app/models/run.dart';
import 'package:soal2_profil_app/screens/run_history_screen.dart';
import 'package:soal2_profil_app/screens/run_screen.dart';

/// Dashboard setelah login.
///
/// Saat dibuka:
/// 1. POST /api/me/login
/// 2. POST /api/me/devices
/// 3. Memuat jumlah chat belum dibaca.
class DashboardScreen extends StatefulWidget {
  final User user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<UserProfile> _profileFuture;
  UserProfile? _currentProfile;

  final int _unread = 0;
  int _chatUnread = 0;
  StreakSummary? _streakSummary;
  RunTotals? _runTotals;
  StreamSubscription? _messageSub;

  @override
  void initState() {
    super.initState();

    _profileFuture = _syncWithBackend();

    // Perbarui badge ketika notifikasi masuk.
    _messageSub = NotificationService.onForegroundMessage.listen(
      (_) => _loadUnread(),
    );
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    super.dispose();
  }

  // ================================================================
  // BACKEND SYNCHRONIZATION
  // ================================================================

  /// Sinkronisasi profil dan perangkat dengan backend.
  Future<UserProfile> _syncWithBackend() async {
    final profile = await ApiService.login();

    // Daftarkan FCM token perangkat.
    // Jika gagal, profil tetap ditampilkan.
    try {
      final token = await NotificationService.getToken();

      if (token != null) {
        await ApiService.registerDevice(token);
      }
    } on ApiException catch (e) {
      debugPrint('[API] Gagal mendaftarkan device: $e');
    }

    await _loadUnread();

    if (mounted) {
      setState(() {
        _currentProfile = profile;
      });
    }
    return profile;
  }

  /// Memuat jumlah pesan chat belum dibaca dan ringkasan streak.
  Future<void> _loadUnread() async {
    try {
      final chats = await ApiService.getChats();

      if (!mounted) return;

      setState(() {
        _chatUnread = chats.totalUnread;
      });
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat jumlah chat belum dibaca: $e');
    }
    try {
      final runs = await ApiService.getRuns(limit: 1);
      if (mounted) setState(() => _runTotals = runs.totals);
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat ringkasan lari: $e');
    }

    try {
      final streaks = await ApiService.getMyStreaks();
      if (!mounted) return;
      setState(() {
        _streakSummary = streaks;
      });
    } on ApiException catch (e) {
      debugPrint('[API] Gagal memuat ringkasan streak: $e');
    }
  }

  /// Memuat ulang profil ketika terjadi kesalahan.
  void _retry() {
    setState(() {
      _currentProfile = null;
      _profileFuture = _syncWithBackend();
    });
  }

  // ================================================================
  // NAVIGATION
  // ================================================================

  /// Membuka halaman profil.
  Future<void> _openProfile(UserProfile profile) async {
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(
          profile: profile,
          fallbackPhotoUrl: widget.user.photoURL,
        ),
      ),
    );

    if (!mounted) return;

    if (updated != null) {
      setState(() {
        _currentProfile = updated;
        _profileFuture = Future.value(updated);
      });
    }
  }

  /// Membuka kotak masuk notifikasi.
  Future<void> _openInbox() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InboxScreen()),
    );

    if (!mounted) return;

    // Perbarui jumlah pesan chat setelah kembali.
    await _loadUnread();
  }

  /// Membuka daftar percakapan.
  Future<void> _openChats() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatListScreen()),
    );

    if (!mounted) return;

    await _loadUnread();
  }

  Future<void> _openRun() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RunScreen()),
    );
    if (!mounted) return;
    await _loadUnread();
  }

  Future<void> _openRunHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RunHistoryScreen()),
    );
    if (!mounted) return;
    await _loadUnread();
  }

  /// Membuka halaman Chat Streak & Badge.
  Future<void> _openStreaks() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StreaksScreen()),
    );

    if (!mounted) return;

    await _loadUnread();
  }

  // ================================================================
  // LOGOUT
  // ================================================================

  /// Logout dan hapus registrasi FCM token dari backend.
  Future<void> _logout() async {
    try {
      final token = await NotificationService.getToken();

      if (token != null) {
        await ApiService.unregisterDevice(token);
      }
    } on ApiException catch (e) {
      debugPrint('[API] Gagal menghapus device: $e');
    }

    await FirebaseAuth.instance.signOut();
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          // Tombol Chat.
          IconButton(
            tooltip: 'Chat',
            onPressed: _openChats,
            icon: Badge(
              isLabelVisible: _chatUnread > 0,
              label: Text('$_chatUnread'),
              child: const Icon(Icons.chat),
            ),
          ),

          // Tombol Notifikasi.
          IconButton(
            tooltip: 'Kotak Masuk',
            onPressed: _openInbox,
            icon: Badge(
              isLabelVisible: _unread > 0,
              label: Text('$_unread'),
              child: const Icon(Icons.notifications),
            ),
          ),

          // Tombol Profil.
          if (_currentProfile != null)
            IconButton(
              tooltip: 'Profil',
              icon: const Icon(Icons.person),
              onPressed: () => _openProfile(_currentProfile!),
            ),

          // Tombol Logout.
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),

      body: FutureBuilder<UserProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          // Loading.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error.
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      snapshot.error.toString(),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          // Data profil berhasil dimuat.
          if (!snapshot.hasData) {
            return const Center(child: Text('Data profil tidak tersedia'));
          }

          return _buildDashboard(snapshot.data!);
        },
      ),
    );
  }

  // ================================================================
  // DASHBOARD CONTENT
  // ================================================================

  Widget _buildDashboard(UserProfile profile) {
    final photo = profile.photoUrl ?? widget.user.photoURL;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // Ringkasan akun → buka halaman Profil terpisah.
        Card(
          elevation: 2,
          child: ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundImage: photo != null ? NetworkImage(photo) : null,
              child: photo == null
                  ? Text(
                      profile.displayName.isNotEmpty
                          ? profile.displayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 20),
                    )
                  : null,
            ),
            title: Text(
              profile.displayName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              profile.isComplete
                  ? profile.email
                  : 'Profil belum lengkap — ketuk untuk melengkapi',
              style: profile.isComplete
                  ? null
                  : TextStyle(color: Colors.orange.shade800),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openProfile(profile),
          ),
        ),

        const SizedBox(height: 8),

        // Ringkasan Chat Streak & Badge.
        StreakBadgeCard(summary: _streakSummary, onTap: _openStreaks),

        const SizedBox(height: 8),

        // Kotak masuk.
        Card(
          elevation: 2,
          child: ListTile(
            leading: const Icon(Icons.inbox),
            title: const Text('Kotak Masuk'),
            subtitle: Text(
              _unread > 0 ? '$_unread belum dibaca' : 'Semua sudah dibaca',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openInbox,
          ),
        ),

        // Chat.
        Card(
          elevation: 2,
          child: ListTile(
            leading: const Icon(Icons.chat, color: Color(0xFF075E54)),
            title: const Text('Chat'),
            subtitle: Text(
              _chatUnread > 0
                  ? '$_chatUnread pesan belum dibaca'
                  : 'Kirim pesan ke teman & dosen',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openChats,
          ),
        ),

        const SizedBox(height: 8),

        // Informasi teknis FCM.
        const ExpansionTile(
          title: Text('Info teknis: FCM Token'),
          children: [FcmTokenCard()],
        ),
        const SizedBox(height: 8),
        // [Materi 12] kartu Lari: buka pelacak, atau langsung ke Riwayat
        Card(
          elevation: 2,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _openRun,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Colors.deepOrange.shade700,
                    child: const Icon(
                      Icons.directions_run,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lari',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          (_runTotals?.totalRuns ?? 0) > 0
                              ? 'Total ${formatJarak(_runTotals!.totalDistanceM)} km • ${_runTotals!.totalRuns} lari'
                              : 'Lacak jarak, waktu & pace lari Anda',
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onSurface
                                .withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _openRunHistory,
                    child: const Text('Riwayat'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
