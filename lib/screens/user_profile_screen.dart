import 'package:material_ui/material_ui.dart';

import 'package:soal2_profil_app/models/user_profile.dart';
import 'package:soal2_profil_app/screens/profile_screen.dart';

/// Halaman profil user yang terpisah dari Dashboard.
///
/// Menampilkan ringkasan identitas user (foto, nama, email, NIM, prodi,
/// angkatan, no. HP, role) serta tombol untuk membuka form ubah profil.
/// Saat ditutup, mengembalikan [UserProfile] terbaru jika ada perubahan.
class UserProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final String? fallbackPhotoUrl;

  const UserProfileScreen({
    super.key,
    required this.profile,
    this.fallbackPhotoUrl,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late UserProfile _profile;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(profile: _profile)),
    );

    if (!mounted || updated == null) return;

    setState(() {
      _profile = updated;
      _hasChanges = true;
    });
  }

  void _closeWithResult() {
    Navigator.pop(context, _hasChanges ? _profile : null);
  }

  @override
  Widget build(BuildContext context) {
    final photo = _profile.photoUrl ?? widget.fallbackPhotoUrl;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeWithResult();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profil'),
          leading: BackButton(onPressed: _closeWithResult),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Ubah profil',
              onPressed: _openEditProfile,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Foto profil.
            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundImage: photo != null ? NetworkImage(photo) : null,
                child: photo == null
                    ? Text(
                        _profile.displayName.isNotEmpty
                            ? _profile.displayName[0].toUpperCase()
                            : '?',
                        style: const TextStyle(fontSize: 36),
                      )
                    : null,
              ),
            ),

            const SizedBox(height: 12),

            // Nama pengguna.
            Text(
              _profile.displayName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            Text(_profile.email, textAlign: TextAlign.center),

            const SizedBox(height: 16),

            // Peringatan jika profil belum lengkap.
            if (!_profile.isComplete)
              Card(
                color: Colors.orange.shade50,
                child: ListTile(
                  leading: const Icon(Icons.info, color: Colors.orange),
                  title: const Text('Lengkapi profil Anda'),
                  subtitle: const Text('NIM dan Program Studi belum diisi'),
                  onTap: _openEditProfile,
                ),
              ),

            // Informasi profil.
            Card(
              elevation: 2,
              child: Column(
                children: [
                  _row('NIM', _profile.nim),
                  _row('Program Studi', _profile.prodi),
                  _row('Angkatan', _profile.angkatan?.toString()),
                  _row('No. HP', _profile.phone),
                  _row('Role', _profile.role),
                  ListTile(
                    trailing: const Icon(Icons.edit),
                    title: const Text('Ubah profil'),
                    onTap: _openEditProfile,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String? value) {
    return ListTile(
      dense: true,
      title: Text(label, style: const TextStyle(color: Colors.grey)),
      trailing: Text(value ?? '-', style: const TextStyle(fontSize: 15)),
    );
  }
}
