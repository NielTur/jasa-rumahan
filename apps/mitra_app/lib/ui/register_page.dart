import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../service/auth_service.dart';
import '../theme/app_colors.dart';

typedef PickedPhotoData = ({Uint8List bytes, String fileName});

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.onRegisterSuccess,
    required this.onBackToLogin,
    this.authService,
    this.onPickPhoto,
  });

  final ValueChanged<AuthUser> onRegisterSuccess;
  final VoidCallback onBackToLogin;
  final AuthService? authService;
  final Future<PickedPhotoData?> Function()? onPickPhoto;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const int _maxPhotoBytes = 5 * 1024 * 1024; // 5 MB

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _areaController = TextEditingController();
  final _imagePicker = ImagePicker();

  late final AuthService _authService;

  Uint8List? _photoBytes;
  String? _photoFileName;
  String? _photoError;

  bool _isLoading = false;
  bool _isPickingPhoto = false;
  bool _isPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isLoading || _isPickingPhoto) return;

    setState(() => _isPickingPhoto = true);

    try {
      PickedPhotoData? picked;
      if (widget.onPickPhoto != null) {
        picked = await widget.onPickPhoto!();
      } else {
        final file = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1200,
          imageQuality: 85,
        );
        if (file != null) {
          final bytes = await file.readAsBytes();
          final fileName = file.name.trim().isNotEmpty
              ? file.name.trim()
              : 'foto-wajah-mitra.jpg';
          picked = (bytes: bytes, fileName: fileName);
        }
      }

      if (!mounted || picked == null) return;

      if (picked.bytes.isEmpty) {
        setState(() {
          _photoError = 'Berkas foto kosong. Pilih foto wajah yang valid.';
        });
        _showMessage(_photoError!);
        return;
      }

      if (picked.bytes.length > _maxPhotoBytes) {
        setState(() {
          _photoError = 'Ukuran foto maksimal 5 MB.';
        });
        _showMessage(_photoError!);
        return;
      }

      setState(() {
        _photoBytes = picked!.bytes;
        _photoFileName = picked.fileName;
        _photoError = null;
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('Gagal membuka galeri foto. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _register() async {
    final formValid = _formKey.currentState!.validate();
    final hasPhoto = _photoBytes != null && _photoBytes!.isNotEmpty;

    if (!hasPhoto) {
      const errorText = 'Foto profil wajah wajib diunggah.';
      setState(() => _photoError = errorText);
      _showMessage(errorText);
      return;
    }

    if (!formValid) return;

    setState(() {
      _isLoading = true;
      _photoError = null;
    });

    try {
      final user = await _authService.register(
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        passwordConfirmation: _confirmationController.text,
        serviceArea: _areaController.text.trim(),
        photoBytes: _photoBytes!,
        photoFileName: _photoFileName ?? 'foto-wajah-mitra.jpg',
      );

      if (!mounted) return;
      widget.onRegisterSuccess(user);
    } on ApiException catch (error) {
      if (!mounted) return;
      final validationMsg = error.errors.values
          .expand((messages) => messages)
          .join('\n');
      _showMessage(validationMsg.isNotEmpty ? validationMsg : error.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Terjadi kesalahan. Silakan coba lagi.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
  }

  Widget _buildPhotoPickerCard() {
    final hasPhoto = _photoBytes != null && _photoBytes!.isNotEmpty;
    final hasError = _photoError != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasError
              ? AppColors.coralDanger
              : (hasPhoto ? AppColors.emeraldActive : AppColors.borderHairline),
          width: hasError ? 1.4 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Foto Profil Wajah',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? AppColors.mintTint
                      : AppColors.coralDanger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hasPhoto ? 'Terpilih' : 'Wajib',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: hasPhoto
                        ? AppColors.forestDeep
                        : AppColors.coralDanger,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(52),
            onTap: (_isLoading || _isPickingPhoto) ? null : _pickPhoto,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceSand,
                    border: Border.all(
                      color: hasError
                          ? AppColors.coralDanger
                          : (hasPhoto
                                ? AppColors.emeraldActive
                                : AppColors.borderHairline),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: hasPhoto
                        ? Image.memory(
                            _photoBytes!,
                            width: 96,
                            height: 96,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.person_rounded,
                              size: 44,
                              color: AppColors.forestDeep,
                            ),
                          )
                        : const Icon(
                            Icons.add_a_photo_outlined,
                            size: 36,
                            color: AppColors.forestDeep,
                          ),
                  ),
                ),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.forestDeep,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: _isPickingPhoto
                      ? const Padding(
                          padding: EdgeInsets.all(6),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          hasPhoto ? Icons.edit_rounded : Icons.camera_alt_rounded,
                          size: 15,
                          color: Colors.white,
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.forestDeep,
              side: const BorderSide(color: AppColors.emeraldActive),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: (_isLoading || _isPickingPhoto) ? null : _pickPhoto,
            icon: Icon(
              hasPhoto ? Icons.photo_library_outlined : Icons.upload_rounded,
              size: 18,
            ),
            label: Text(hasPhoto ? 'Ganti Foto Wajah' : 'Pilih Foto Wajah'),
          ),
          const SizedBox(height: 8),
          Text(
            hasPhoto && _photoFileName != null
                ? 'Foto dipilih: $_photoFileName'
                : 'Wajib menggunakan foto wajah asli agar customer mengenali Anda.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: hasPhoto ? AppColors.forestDeep : AppColors.textSecondary,
            ),
          ),
          if (hasError) ...[
            const SizedBox(height: 6),
            Text(
              _photoError!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.coralDanger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _isLoading ? null : widget.onBackToLogin,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Registrasi Mitra'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Buat Akun Mitra',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Daftar sekarang, lalu pilih hingga 5 layanan yang kamu kuasai.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    _buildPhotoPickerCard(),
                    const SizedBox(height: 20),
                    _buildField(
                      controller: _nameController,
                      label: 'Nama Lengkap',
                      hint: 'Masukkan nama lengkap',
                      icon: Icons.person_outline,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        if (value.trim().length > 100) {
                          return 'Nama maksimal 100 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      controller: _phoneController,
                      label: 'Nomor HP',
                      hint: 'Contoh: 081234567890',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor HP wajib diisi.';
                        }
                        if (!RegExp(
                          r'^08[0-9]{8,12}$',
                        ).hasMatch(value.trim())) {
                          return 'Format nomor HP tidak valid (awali 08).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Minimal 8 karakter',
                      icon: Icons.lock_outline,
                      obscureText: !_isPasswordVisible,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _isPasswordVisible = !_isPasswordVisible;
                          });
                        },
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password wajib diisi.';
                        }
                        if (value.length < 8) {
                          return 'Password minimal 8 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildField(
                      controller: _confirmationController,
                      label: 'Konfirmasi Password',
                      hint: 'Ulangi password',
                      icon: Icons.lock_outline,
                      obscureText: true,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Konfirmasi password wajib diisi.';
                        }
                        if (value != _passwordController.text) {
                          return 'Konfirmasi password tidak sama.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // CR-21: Bio dihapus, Area Layanan wajib diisi
                    _buildField(
                      controller: _areaController,
                      label: 'Area Layanan',
                      hint: 'Contoh: Bekasi, Jakarta Timur',
                      icon: Icons.location_on_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Area layanan wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Lanjut Pilih Layanan Jasa'),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: _isLoading ? null : widget.onBackToLogin,
                      child: const Text('Sudah punya akun? Masuk'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon),
            suffixIcon: suffixIcon,
          ),
          validator: validator,
        ),
      ],
    );
  }
}
