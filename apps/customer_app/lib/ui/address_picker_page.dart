import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/customer_address_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Halaman Pilih Alamat & Form Tambah/Ubah Alamat ala Shopee (CR-22).
class AddressPickerPage extends StatefulWidget {
  final CustomerAddress? initialSelected;
  final bool isGuest;
  final String? defaultRecipientName;
  final String? defaultRecipientPhone;

  const AddressPickerPage({
    super.key,
    this.initialSelected,
    this.isGuest = false,
    this.defaultRecipientName,
    this.defaultRecipientPhone,
  });

  @override
  State<AddressPickerPage> createState() => _AddressPickerPageState();
}

class _AddressPickerPageState extends State<AddressPickerPage> {
  final CustomerAddressService _service = CustomerAddressService();

  List<CustomerAddress> _addresses = [];
  int? _selectedId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.initialSelected?.id;
    if (widget.isGuest) {
      _loading = false;
      if (widget.initialSelected != null) {
        _addresses = [widget.initialSelected!];
      }
    } else {
      _loadAddresses();
    }
  }

  Future<void> _loadAddresses() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await _service.getAddresses();
      if (!mounted) return;

      setState(() {
        _addresses = list;
        if (_selectedId == null && list.isNotEmpty) {
          _selectedId = list.first.id;
        }
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat daftar alamat.';
        _loading = false;
      });
    }
  }

  Future<void> _openForm({CustomerAddress? existing}) async {
    final result = await Navigator.push<CustomerAddress>(
      context,
      MaterialPageRoute(
        builder: (_) => AddressFormPage(
          existing: existing,
          isGuest: widget.isGuest,
          defaultRecipientName: widget.defaultRecipientName,
          defaultRecipientPhone: widget.defaultRecipientPhone,
        ),
      ),
    );

    if (result == null || !mounted) return;

    if (widget.isGuest) {
      Navigator.pop(context, result);
      return;
    }

    await _loadAddresses();
    if (!mounted) return;
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Pilih Alamat'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadAddresses,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    'Alamat Pengerjaan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                if (_addresses.isEmpty)
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            color: AppColors.mutedStone,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Belum ada alamat tersimpan di akun Anda. Ketuk tombol di bawah untuk menambah alamat.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ..._addresses.map(_buildShopeeAddressTile),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () => _openForm(
                    existing: widget.isGuest ? widget.initialSelected : null,
                  ),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: Text(
                    widget.isGuest && _addresses.isNotEmpty
                        ? 'Ubah Alamat Tamu'
                        : 'Tambah Alamat Baru',
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildShopeeAddressTile(CustomerAddress addr) {
    final selected = widget.isGuest || addr.id == _selectedId;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.pop(context, addr),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected
                      ? AppColors.emeraldActive
                      : AppColors.mutedStone,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            addr.recipientName,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                        const Text(
                          '  |  ',
                          style: TextStyle(color: AppColors.borderHairline),
                        ),
                        Text(
                          addr.recipientPhone,
                          style: AppTheme.mono(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mutedStone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      addr.fullAddress,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    if (addr.regionLine.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        addr.regionLine,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.charcoalSlate,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        if (addr.isPrimary)
                          _tagBox(
                            'Utama',
                            color: AppColors.emeraldActive,
                            filled: false,
                          ),
                        _tagBox(
                          addr.label,
                          color: AppColors.forestDeep,
                          filled: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _openForm(existing: addr),
                child: const Text('Ubah'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tagBox(String text, {required Color color, required bool filled}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? AppColors.mintTint : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: filled ? null : Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class AddressFormPage extends StatefulWidget {
  final CustomerAddress? existing;
  final bool isGuest;
  final String? defaultRecipientName;
  final String? defaultRecipientPhone;

  const AddressFormPage({
    super.key,
    this.existing,
    this.isGuest = false,
    this.defaultRecipientName,
    this.defaultRecipientPhone,
  });

  @override
  State<AddressFormPage> createState() => _AddressFormPageState();
}

class _AddressFormPageState extends State<AddressFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = CustomerAddressService();

  late String _label;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _provinceCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _addressCtrl;
  late bool _isPrimary;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _label = (e?.label == 'Apartemen') ? 'Apartemen' : 'Rumah';
    _nameCtrl = TextEditingController(
      text: e?.recipientName ?? widget.defaultRecipientName ?? '',
    );
    _phoneCtrl = TextEditingController(
      text: e?.recipientPhone ?? widget.defaultRecipientPhone ?? '',
    );
    _provinceCtrl = TextEditingController(text: e?.province ?? '');
    _cityCtrl = TextEditingController(text: e?.city ?? '');
    _addressCtrl = TextEditingController(text: e?.fullAddress ?? '');
    _isPrimary = e?.isPrimary ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _provinceCtrl.dispose();
    _cityCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (widget.isGuest) {
      Navigator.pop(
        context,
        CustomerAddress(
          label: _label,
          recipientName: _nameCtrl.text.trim(),
          recipientPhone: _phoneCtrl.text.trim(),
          province: _provinceCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          fullAddress: _addressCtrl.text.trim(),
          isPrimary: true,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final saved = widget.existing?.id != null
          ? await _service.updateAddress(
              id: widget.existing!.id!,
              label: _label,
              recipientName: _nameCtrl.text,
              recipientPhone: _phoneCtrl.text,
              province: _provinceCtrl.text,
              city: _cityCtrl.text,
              fullAddress: _addressCtrl.text,
              isPrimary: _isPrimary,
            )
          : await _service.createAddress(
              label: _label,
              recipientName: _nameCtrl.text,
              recipientPhone: _phoneCtrl.text,
              province: _provinceCtrl.text,
              city: _cityCtrl.text,
              fullAddress: _addressCtrl.text,
              isPrimary: _isPrimary,
            );

      if (!mounted) return;
      Navigator.pop(context, saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      final msg = e.errors.values.expand((m) => m).join('\n');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg.isNotEmpty ? msg : e.message),
          backgroundColor: AppColors.coralDanger,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan alamat.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          widget.existing == null ? 'Alamat Baru' : 'Ubah Alamat',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kontak Penerima',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Telepon (08...)',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nomor telepon wajib diisi.';
                        }
                        if (!RegExp(r'^08[0-9]{8,12}$').hasMatch(v.trim())) {
                          return 'Gunakan nomor diawali 08 (10-14 digit).';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail Alamat',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    // Urutan sesuai permintaan: 1. Label, 2. Provinsi, 3. Kota/Kab, 4. Alamat Lengkap
                    DropdownButtonFormField<String>(
                      initialValue: _label,
                      decoration: const InputDecoration(
                        labelText: 'Label Alamat',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Rumah', child: Text('Rumah')),
                        DropdownMenuItem(
                          value: 'Apartemen',
                          child: Text('Apartemen'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _label = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _provinceCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Provinsi',
                        prefixIcon: Icon(Icons.map_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Provinsi wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kota / Kabupaten',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Kota / Kabupaten wajib diisi.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Lengkap',
                        hintText: 'Nama jalan, blok, nomor rumah, RT/RW',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Alamat lengkap wajib diisi.'
                          : null,
                    ),
                    if (!widget.isGuest) ...[
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Atur sebagai Alamat Utama'),
                        value: _isPrimary,
                        activeThumbColor: AppColors.forestDeep,
                        onChanged: (v) => setState(() => _isPrimary = v),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'Menyimpan...' : 'Simpan Alamat'),
            ),
          ],
        ),
      ),
    );
  }
}
