import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/mitra_profile_service.dart';
import '../theme/app_colors.dart';

/// Halaman Profil Mitra (CR-26):
/// Fokus pada identitas mitra, Area Layanan (wajib), dan tombol Aktif/Nonaktif menerima pesanan.
/// Pengaturan jadwal operasional harian tidak diperlukan lagi karena mengikuti tombol Aktif/Nonaktif
/// dalam jam operasional sistem 08:00–20:00 WIB.
class ProfilePage extends StatefulWidget {
  final int refreshTick;

  const ProfilePage({super.key, this.refreshTick = 0});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _service = MitraProfileService();
  final _areaController = TextEditingController();

  MitraProfile? _profile;

  bool _isLoading = true;
  bool _isSavingProfile = false;
  bool _isAvailable = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant ProfilePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profile = await _service.getProfile();
      if (!mounted) return;

      setState(() {
        _profile = profile;
        _areaController.text = profile.serviceArea ?? '';
        _isAvailable = profile.isAvailable;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal mengambil profil Mitra.');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (_areaController.text.trim().isEmpty) {
      _message('Area layanan wajib diisi.');
      return;
    }

    setState(() => _isSavingProfile = true);

    try {
      final result = await _service.updateProfile(
        serviceArea: _areaController.text.trim(),
        isAvailable: _isAvailable,
      );

      if (!mounted) return;
      setState(() {
        _profile = result;
        _isAvailable = result.isAvailable;
      });
      _message(
        _isAvailable
            ? 'Profil disimpan. Status Mitra Aktif menerima pesanan.'
            : 'Profil disimpan. Status Mitra Nonaktif sementara.',
      );
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Gagal memperbarui profil.');
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadProfile,
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_profile == null) {
      return const Center(child: Text('Profil tidak tersedia.'));
    }

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          _accountCard(),
          const SizedBox(height: 18),
          _profileForm(),
        ],
      ),
    );
  }

  Widget _accountCard() {
    final isApproved = _profile!.verificationStatus == 'approved';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.forestDeep,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                _profile!.fullName.isNotEmpty
                    ? _profile!.fullName[0].toUpperCase()
                    : 'M',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _profile!.fullName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _profile!.phone,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isApproved
                          ? AppColors.mintTint
                          : AppColors.surfaceSand,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isApproved
                          ? 'Mitra Terverifikasi'
                          : 'Status: ${_profile!.verificationStatus ?? '-'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.forestDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi & Status Ketersediaan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _areaController,
              decoration: const InputDecoration(
                labelText: 'Area layanan (Wajib)',
                hintText: 'Contoh: Bekasi dan Jakarta Timur',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: _isAvailable
                    ? AppColors.mintTint.withValues(alpha: 0.65)
                    : AppColors.surfaceSand,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isAvailable
                      ? AppColors.emeraldActive
                      : AppColors.borderHairline,
                ),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _isAvailable ? 'Status Mitra: Aktif' : 'Status Mitra: Nonaktif',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: _isAvailable
                        ? AppColors.forestDeep
                        : AppColors.charcoalSlate,
                  ),
                ),
                subtitle: Text(
                  _isAvailable
                      ? 'Siap menerima tawaran pesanan masuk (08:00–20:00 WIB).'
                      : 'Tidak menerima tawaran pesanan sementara waktu.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: _isAvailable,
                activeTrackColor: AppColors.primary,
                onChanged: (value) => setState(() => _isAvailable = value),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSavingProfile ? null : _saveProfile,
                child: _isSavingProfile
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
