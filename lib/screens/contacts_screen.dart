import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:soal2_profil_app/api/api_service.dart';
import 'package:soal2_profil_app/models/chat.dart';
import 'package:soal2_profil_app/screens/chat_room_screen.dart';
import 'package:soal2_profil_app/widgets/chat_widget.dart';

/// [Materi 10]
/// Memilih kontak untuk memulai percakapan.
///
/// Endpoint:
/// GET  /api/me/contacts
/// POST /api/me/chats
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  late Future<List<ChatUser>> _future;

  Timer? _debounce;

  bool _opening = false;

  @override
  void initState() {
    super.initState();

    _future = ApiService.getContacts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  // ================================================================
  // SEARCH CONTACTS
  // ================================================================

  /// Mencari kontak setelah user berhenti mengetik selama 400 ms.
  void _onSearch(String text) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;

      setState(() {
        _future = ApiService.getContacts(search: text.trim());
      });
    });
  }

  // ================================================================
  // OPEN CHAT
  // ================================================================

  /// Membuka percakapan dengan kontak yang dipilih.
  Future<void> _start(ChatUser user) async {
    if (_opening) return;

    setState(() {
      _opening = true;
    });

    try {
      // POST /api/me/chats
      // Server mengembalikan percakapan lama atau baru.
      final chat = await ApiService.openChat(user.id);

      if (!mounted) return;

      // Mengganti halaman kontak dengan ruang chat.
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            chatId: chat.id,
            title: chat.title,
            avatarSeed: user.id,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _opening = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _opening = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka percakapan. Silakan coba lagi.'),
        ),
      );

      debugPrint('[CHAT] Gagal membuka percakapan: $e');
    }
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: ChatColors.appBar(context),
        foregroundColor: Colors.white,
        title: const Text('Pilih kontak'),
      ),

      body: Column(
        children: [
          // Search field.
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearch,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari nama, email, atau NIM',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),

          // Loading indicator ketika membuka percakapan.
          if (_opening) const LinearProgressIndicator(),

          // Contact list.
          Expanded(
            child: FutureBuilder<List<ChatUser>>(
              future: _future,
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
                          const Icon(
                            Icons.cloud_off,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                _future = ApiService.getContacts();
                              });
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final users = snapshot.data ?? [];

                // Empty state.
                if (users.isEmpty) {
                  return const Center(child: Text('Kontak tidak ditemukan'));
                }

                // Contact list.
                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];

                    final info = [
                      user.nim,
                      user.prodi,
                    ].whereType<String>().join(' • ');

                    return ListTile(
                      leading: ChatAvatar(
                        name: user.displayName,
                        seed: user.id,
                      ),

                      title: Text(user.displayName),

                      subtitle: Text(info.isEmpty ? user.email : info),

                      trailing: user.role == 'mahasiswa'
                          ? null
                          : Chip(
                              label: Text(user.role),
                              visualDensity: VisualDensity.compact,
                            ),

                      enabled: !_opening,

                      onTap: _opening ? null : () => _start(user),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
