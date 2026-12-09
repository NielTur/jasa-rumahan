import 'dart:typed_data';

import 'package:core/core.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../service/mitra_order_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'mitra_chat_page.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderCode;
  final MitraOrderService? orderService;

  const OrderDetailPage({
    super.key,
    required this.orderCode,
    this.orderService,
  });

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late final MitraOrderService _service;
  final _picker = ImagePicker();

  MitraOrder? _order;
  bool _loading = true;
  bool _processing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.orderService ?? MitraOrderService();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _service.getOrderDetail(widget.orderCode);
      if (!mounted) return;
      setState(() => _order = result);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ApiException
            ? error.message
            : 'Gagal memuat detail pesanan.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? get _nextAction {
    switch (_order?.orderStatus) {
      case 'confirmed':
        return _order?.paymentStatus == 'paid' ? 'depart' : null;
      case 'on_the_way':
        return 'arrive';
      case 'arrived':
        return 'start';
      case 'in_progress':
        return 'finish';
      default:
        return null;
    }
  }

  String get _actionLabel =>
      const {
        'depart': 'Berangkat ke Lokasi',
        'arrive': 'Konfirmasi Tiba di Lokasi',
        'start': 'Mulai Pengerjaan Sekarang',
        'finish': 'Unggah Foto Bukti & Selesaikan',
      }[_nextAction] ??
      '';

  IconData get _actionIcon => switch (_nextAction) {
    'depart' => Icons.near_me_outlined,
    'arrive' => Icons.place_outlined,
    'start' => Icons.play_circle_outline_rounded,
    'finish' => Icons.add_a_photo_outlined,
    _ => Icons.arrow_forward_rounded,
  };

  String _statusLabel(String value) =>
      const {
        'waiting_payment': 'Menunggu Pembayaran',
        'confirmed': 'Siap Berangkat',
        'on_the_way': 'Dalam Perjalanan',
        'arrived': 'Sudah Tiba di Lokasi',
        'in_progress': 'Sedang Dikerjakan',
        'mitra_completed': 'Menunggu Konfirmasi Customer',
        'completed': 'Selesai · Terkonfirmasi',
        'cancelled': 'Dibatalkan',
      }[value] ??
      value;

  Future<void> _handlePrimaryAction() async {
    final action = _nextAction;
    if (action == null || _order == null) return;

    if (action == 'finish') {
      await _openFinishWithPhotoSheet();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_actionLabel),
        content: const Text(
          'Pastikan status lapangan sudah sesuai sebelum melanjutkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);
    try {
      final updated = await _service.advanceStatus(_order!.orderCode, action);
      if (!mounted) return;
      setState(() => _order = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tahap pengerjaan diperbarui.')),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Gagal memperbarui status.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
      await _loadDetail();
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  /// CR-18 (Revisi Dosen #3): Mitra wajib mengunggah foto hasil pekerjaan.
  Future<void> _openFinishWithPhotoSheet() async {
    Uint8List? selectedBytes;
    String? selectedName;
    final noteCtrl = TextEditingController();
    var submitting = false;
    String? sheetError;

    final updatedOrder = await showModalBottomSheet<MitraOrder>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> pickFrom(ImageSource source) async {
              try {
                final picked = await _picker.pickImage(
                  source: source,
                  maxWidth: 1600,
                  imageQuality: 82,
                );
                if (picked == null) return;
                final bytes = await picked.readAsBytes();
                setSheetState(() {
                  selectedBytes = bytes;
                  selectedName = picked.name.isNotEmpty
                      ? picked.name
                      : 'laporan-mitra.jpg';
                  sheetError = null;
                });
              } catch (_) {
                setSheetState(() {
                  sheetError = 'Gagal mengambil foto. Coba pilih dari galeri/berkas.';
                });
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Laporan Foto Penyelesaian',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unggah foto area yang telah selesai dikerjakan sebagai bukti ke customer.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    if (selectedBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(
                          selectedBytes!,
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSand,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderHairline),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 36,
                              color: AppColors.forestDeep,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Belum ada foto dipilih',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: submitting
                                ? null
                                : () => pickFrom(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: const Text('Pilih Foto'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: submitting
                                ? null
                                : () => pickFrom(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined, size: 18),
                            label: const Text('Kamera'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 2,
                      maxLength: 500,
                      decoration: const InputDecoration(
                        labelText: 'Catatan laporan pengerjaan (opsional)',
                        hintText: 'Contoh: Ruang tamu, teras, dan dapur sudah bersih.',
                      ),
                    ),
                    if (sheetError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        sheetError!,
                        style: const TextStyle(
                          color: AppColors.coralDanger,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.forestDeep,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: (submitting || selectedBytes == null)
                          ? null
                          : () async {
                              setSheetState(() {
                                submitting = true;
                                sheetError = null;
                              });
                              try {
                                final result = await _service.finishWithReport(
                                  orderCode: _order!.orderCode,
                                  photoBytes: selectedBytes!,
                                  fileName: selectedName ?? 'laporan.jpg',
                                  completionNote: noteCtrl.text,
                                );
                                if (!sheetCtx.mounted) return;
                                Navigator.pop(sheetCtx, result);
                              } on ApiException catch (e) {
                                setSheetState(() {
                                  submitting = false;
                                  sheetError = e.message;
                                });
                              } catch (_) {
                                setSheetState(() {
                                  submitting = false;
                                  sheetError = 'Gagal mengunggah laporan foto.';
                                });
                              }
                            },
                      icon: submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        submitting
                            ? 'Mengunggah Laporan...'
                            : 'Kirim Foto & Selesaikan Pekerjaan',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    noteCtrl.dispose();

    if (updatedOrder != null && mounted) {
      setState(() => _order = updatedOrder);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto laporan terkirim! Menunggu konfirmasi customer.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tugas Mitra'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadDetail,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && order == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && order == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadDetail,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            )
          : order == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _buildTaskSummaryCard(order),
                const SizedBox(height: 14),
                _buildCustomerAndChatCard(order),
                if (order.completionReport != null &&
                    order.completionReport!.photoUrl.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _buildReportPreviewCard(order.completionReport!),
                ],
                const SizedBox(height: 16),
                _buildStageAndActionCard(order),
              ],
            ),
    );
  }

  Widget _buildTaskSummaryCard(MitraOrder order) {
    final isPaid = order.paymentStatus == 'paid';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TUGAS · #${order.orderCode}',
                  style: AppTheme.mono(
                    fontSize: 11,
                    color: AppColors.mutedStone,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isPaid ? AppColors.mintTint : AppColors.surfaceSand,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isPaid ? 'BAYAR: PAID' : 'MENUNGGU BAYAR',
                    style: AppTheme.mono(
                      fontSize: 10,
                      color: isPaid
                          ? AppColors.forestDeep
                          : AppColors.amberWarning,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    order.serviceNames.length > 1
                        ? '${order.serviceNames.length} Layanan Terpilih'
                        : order.serviceName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  AppFormatters.currency(order.totalPrice),
                  style: AppTheme.mono(
                    fontSize: 18,
                    color: AppColors.forestDeep,
                  ),
                ),
              ],
            ),
            if (order.serviceNames.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: order.serviceNames
                    .map(
                      (name) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mintTint.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          name,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: AppColors.forestDeep,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              order.scheduledAt != null
                  ? '${order.propertySizeName} · ${AppFormatters.dateTime(order.scheduledAt!)} WIB · ± ${order.durationMinutes} mnt'
                  : '${order.propertySizeName} · ± ${order.durationMinutes} mnt',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (order.addons.isNotEmpty) ...[
              const Divider(height: 22),
              ...order.addons.map(
                (addon) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add-on: ${addon.name} x${addon.quantity}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      Text(
                        '+${AppFormatters.currency(addon.subtotal)}',
                        style: AppTheme.mono(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _callCustomer(String phone) async {
    final dialNumber = phone.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (dialNumber.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Nomor telepon customer belum tersedia.')),
        );
      return;
    }

    final uri = Uri(scheme: 'tel', path: dialNumber);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Perangkat ini tidak mendukung panggilan telepon langsung.',
              ),
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka aplikasi telepon di perangkat ini.'),
          ),
        );
    }
  }

  Widget _buildCustomerAndChatCard(MitraOrder order) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.customerName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.emeraldActive,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    order.serviceAddress,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            if ((order.addressNotes ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Patokan: ${order.addressNotes}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if ((order.customerNote ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Catatan: "${order.customerNote}"',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.charcoalSlate,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.borderHairline),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _callCustomer(order.customerPhone),
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Telepon', maxLines: 1, softWrap: false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mintTint,
                      foregroundColor: AppColors.forestDeep,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MitraChatPage(
                            orderCode: order.orderCode,
                            customerName: order.customerName,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                    ),
                    label: const Text('Chat', maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportPreviewCard(CompletionReport report) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bukti Foto Terkirim',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                report.photoUrl,
                headers: ApiClient.imageHeadersFor(report.photoUrl),
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 120,
                  color: AppColors.surfaceSand,
                  alignment: Alignment.center,
                  child: const Text('Foto laporan tersimpan di server'),
                ),
              ),
            ),
            if (report.note != null) ...[
              const SizedBox(height: 8),
              Text(
                'Catatan: "${report.note}"',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStageAndActionCard(MitraOrder order) {
    final stageIdx = switch (order.orderStatus) {
      'confirmed' => 0,
      'on_the_way' || 'arrived' => 1,
      'in_progress' => 2,
      'mitra_completed' || 'completed' => 3,
      _ => -1,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tahap Pengerjaan',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  _statusLabel(order.orderStatus),
                  style: AppTheme.mono(
                    fontSize: 11,
                    color: AppColors.forestDeep,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(4, (i) {
                const labels = ['Siap', 'OTW', 'Kerja', 'Selesai'];
                final active = stageIdx >= i;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == 3 ? 0 : 6),
                    child: Column(
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.emeraldActive
                                : AppColors.surfaceSand,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          labels[i],
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: active
                                ? AppColors.forestDeep
                                : AppColors.mutedStone,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
            if (_nextAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forestDeep,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: _processing ? null : _handlePrimaryAction,
                icon: _processing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(_actionIcon),
                label: Text(_processing ? 'Memproses...' : _actionLabel),
              ),
            ],
            if (order.orderStatus == 'mitra_completed') ...[
              const SizedBox(height: 12),
              Text(
                'Laporan foto sudah dikirim. Menunggu konfirmasi selesai dari customer.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
