<?php

namespace App\Services;

use App\Models\MitraProfile;
use App\Models\Service;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

// Pengaturan akun mitra: profil, jasa yang ditawarkan, jadwal operasional.
// Controller tipis, semua logika di sini (B-1).
class MitraSetupService
{
    public function updateProfile(MitraProfile $mitra, array $data): MitraProfile
    {
        $mitra->update($data);

        return $mitra->refresh()->load('user');
    }

    // Perbarui foto profil mitra dan bersihkan berkas lama jika sudah tidak dipakai mitra lain.
    public function updateProfilePhoto(MitraProfile $mitra, UploadedFile $photo): MitraProfile
    {
        $newPath = $photo->store('mitra-photos', 'public');
        $oldPath = $mitra->profile_photo_path;

        $mitra->update(['profile_photo_path' => $newPath]);

        if ($oldPath && $oldPath !== $newPath) {
            $stillUsed = MitraProfile::where('profile_photo_path', $oldPath)
                ->where('id', '!=', $mitra->id)
                ->exists();
            if (!$stillUsed && Storage::disk('public')->exists($oldPath)) {
                Storage::disk('public')->delete($oldPath);
            }
        }

        return $mitra->refresh()->load('user');
    }

    // Semua jasa katalog yang aktif + flag `selected` (mitra memilih jasa itu dan statusnya active)
    public function catalogWithSelection(MitraProfile $mitra): Collection
    {
        $aktif = $mitra->services()
            ->wherePivot('status', 'active')
            ->pluck('services.id')
            ->map(fn($id) => (int) $id)
            ->all();

        // CR-16, CR-20, CR-40: pakai foreach (bukan Collection::each(fn() => $s->selected = ...))
        // karena Collection::each() berhenti jika callback mengembalikan false pada jasa pertama yang tidak dipilih.
        $services = Service::with('category')
            ->bookable()
            ->orderBy('category_id')
            ->orderBy('id')
            ->get();

        foreach ($services as $service) {
            $service->selected = in_array((int) $service->id, $aktif, true);
        }

        return $services;
    }

    // Sinkronisasi jasa: yang dipilih jadi active, yang dilepas jadi inactive (tidak dihapus,
    // supaya pasangan mitra+jasa tetap unik dan riwayatnya aman).
    public function syncServices(MitraProfile $mitra, array $serviceIds): Collection
    {
        $serviceIds = array_values(array_unique(array_map('intval', $serviceIds)));

        DB::transaction(function () use ($mitra, $serviceIds) {
            // Kunci baris mitra supaya dua PUT bersamaan tidak sama-sama insert pasangan yang sama (UNIQUE)
            MitraProfile::whereKey($mitra->id)->lockForUpdate()->first();

            // [service_id => 'active'|'inactive'] kondisi sekarang
            $sekarang = $mitra->services()->get()
                ->mapWithKeys(fn($s) => [$s->id => $s->pivot->status]);

            foreach ($serviceIds as $id) {
                if (!$sekarang->has($id)) {
                    $mitra->services()->attach($id, ['status' => 'active']);
                } elseif ($sekarang[$id] !== 'active') {
                    $mitra->services()->updateExistingPivot($id, ['status' => 'active']);
                }
            }

            foreach ($sekarang as $id => $status) {
                if ($status === 'active' && !in_array($id, $serviceIds)) {
                    $mitra->services()->updateExistingPivot($id, ['status' => 'inactive']);
                }
            }
        });

        return $this->catalogWithSelection($mitra);
    }

    public function availabilities(MitraProfile $mitra): Collection
    {
        return $mitra->availabilities()
            ->orderBy('day_of_week')
            ->orderBy('start_time')
            ->get();
    }

    // Replace-all: hapus jadwal lama lalu isi ulang sesuai kiriman. Jadwal bukan master yang
    // dipakai FK transaksi, jadi aman dihapus (B-12 tidak berlaku).
    public function replaceAvailabilities(MitraProfile $mitra, array $rows): Collection
    {
        DB::transaction(function () use ($mitra, $rows) {
            MitraProfile::whereKey($mitra->id)->lockForUpdate()->first();

            $mitra->availabilities()->delete();

            foreach ($rows as $row) {
                $mitra->availabilities()->forceCreate([
                    'day_of_week' => (int) $row['day_of_week'],
                    'start_time' => $row['start_time'],
                    'end_time' => $row['end_time'],
                    'is_active' => $row['is_active'] ?? true,
                ]);
            }
        });

        return $this->availabilities($mitra);
    }
}