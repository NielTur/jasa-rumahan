import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class TrackingCurrentStatus extends StatelessWidget {
  final String orderCode;
  final String status;

  const TrackingCurrentStatus({
    super.key,
    required this.orderCode,
    required this.status,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Saat Ini · #$orderCode',
            style: AppTheme.mono(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.mutedStone,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusLabel(status),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.forestDeep,
            ),
          ),
        ],
      ),
    ),
  );
}

class TrackingProgress extends StatelessWidget {
  final String status;

  const TrackingProgress({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    // Alur D-25: Bayar -> Mitra -> Kerja -> Selesai
    final stage = switch (status) {
      'pending' || 'waiting_payment' => 0,
      'searching_mitra' || 'confirmed' => 1,
      'on_the_way' || 'arrived' || 'in_progress' => 2,
      'mitra_completed' || 'completed' => 3,
      _ => -1,
    };
    final cancelled = status == 'cancelled';

    const labels = ['Bayar', 'Mitra', 'Kerja', 'Selesai'];
    const icons = [
      Icons.payments_outlined,
      Icons.person_pin_circle_outlined,
      Icons.home_repair_service_outlined,
      Icons.verified_outlined,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        child: Row(
          children: List.generate(4, (index) {
            final active = !cancelled && stage >= index;
            final current = !cancelled && stage == index;
            final color = cancelled
                ? AppColors.coralDanger
                : active
                ? AppColors.emeraldActive
                : AppColors.mutedStone;

            return Expanded(
              child: Column(
                children: [
                  Container(
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.emeraldActive
                          : AppColors.surfaceSand,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Icon(icons[index], color: color, size: 22),
                  const SizedBox(height: 6),
                  Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: color,
                      fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class TrackingHistory extends StatelessWidget {
  final List<Map<String, dynamic>> items;

  const TrackingHistory({super.key, required this.items});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riwayat Perubahan Status',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Text(
              'Belum ada riwayat perubahan status.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            ...items.map((item) => _historyItem(context, item)),
        ],
      ),
    ),
  );

  Widget _historyItem(BuildContext context, Map<String, dynamic> item) {
    final status = item['new_status']?.toString() ?? '-';
    final note = item['note']?.toString() ?? '';
    final date = DateTime.tryParse(item['created_at']?.toString() ?? '');

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_rounded,
              color: AppColors.sageFresh,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusLabel(status),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(note, style: Theme.of(context).textTheme.bodySmall),
                ],
                if (date != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${AppFormatters.dateTime(date)} WIB',
                    style: AppTheme.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mutedStone,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String statusLabel(String status) {
  switch (status) {
    case 'pending':
    case 'waiting_payment':
      return 'Menunggu Pembayaran';
    case 'searching_mitra':
      return 'Mencari Mitra Terdekat';
    case 'confirmed':
      return 'Mitra Menerima Pesanan';
    case 'on_the_way':
      return 'Mitra Dalam Perjalanan';
    case 'arrived':
      return 'Mitra Tiba di Lokasi';
    case 'in_progress':
      return 'Sedang Dikerjakan';
    case 'mitra_completed':
      return 'Laporan Foto Siap · Menunggu Konfirmasi';
    case 'completed':
      return 'Pesanan Selesai';
    case 'cancelled':
      return 'Pesanan Dibatalkan';
    default:
      return status.replaceAll('_', ' ');
  }
}
