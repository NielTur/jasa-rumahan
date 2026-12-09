<?php

namespace App\Services;

use App\Exceptions\ApiException;
use App\Models\CustomerAddress;
use App\Models\MitraAvailability;
use App\Models\MitraProfile;
use App\Models\Order;
use App\Models\Rating;
use App\Models\User;
use App\Support\PhoneNormalizer;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Storage;
use Throwable;

// Logika register/login. Controller hanya memanggil class ini (B-1).
class AuthService
{
    /** @return array{0: User, 1: string} [user, token] */
    public function registerCustomer(array $data): array
    {
        return DB::transaction(function () use ($data) {
            $user = User::create([
                'full_name' => $data['full_name'],
                'phone' => $data['phone'],
                'password' => Hash::make($data['password']),
                'role' => 'customer',
                'account_status' => 'active',
            ]);

            // Alamat saat register dijadikan alamat utama
            $alamat = $data['address'];
            CustomerAddress::create([
                'customer_id' => $user->id,
                'address_label' => $alamat['label'],
                'recipient_name' => $user->full_name,
                'recipient_phone' => $user->phone,
                'full_address' => $alamat['full_address'],
                'city' => $alamat['city'] ?? null,
                'province' => $alamat['province'] ?? null,
                'postal_code' => $alamat['postal_code'] ?? null,
                'is_primary' => true,
            ]);

            $this->claimGuestOrders($user);

            return [$user, $this->createToken($user)];
        });
    }

    /** @return array{0: User, 1: string} [user, token] */
    public function registerMitra(array $data, UploadedFile $profilePhoto): array
    {
        $photoPath = $profilePhoto->store('mitra-photos', 'public');

        // users + mitra_profiles harus tersimpan bersamaan, jadi pakai transaksi.
        // Jika transaksi gagal, hapus berkas foto agar tidak meninggalkan file yatim.
        try {
            return DB::transaction(function () use ($data, $photoPath) {
                $user = User::create([
                    'full_name' => $data['full_name'],
                    'phone' => $data['phone'],
                    'password' => Hash::make($data['password']),
                    'role' => 'mitra',
                    'account_status' => 'active',
                ]);

                // D-15: MITRA_AUTO_APPROVE=true -> langsung approved (dev/demo)
                $profil = MitraProfile::create([
                    'user_id' => $user->id,
                    'bio' => $data['bio'] ?? null,
                    'service_area' => $data['service_area'] ?? null,
                    'profile_photo_path' => $photoPath,
                    'verification_status' => config('marketplace.mitra_auto_approve') ? 'approved' : 'pending',
                    'is_available' => true,
                ]);

                // CR-20: Buat jadwal default 08:00-20:00 setiap hari agar mitra baru langsung siap menerima order
                for ($hari = 0; $hari <= 6; $hari++) {
                    MitraAvailability::create([
                        'mitra_id' => $profil->id,
                        'day_of_week' => $hari,
                        'start_time' => '08:00:00',
                        'end_time' => '20:00:00',
                        'is_active' => true,
                    ]);
                }

                Cache::put("mitra:online:{$profil->id}", true, now()->addMinutes(60));

                return [$user, $this->createToken($user)];
            });
        } catch (Throwable $e) {
            if ($photoPath && Storage::disk('public')->exists($photoPath)) {
                Storage::disk('public')->delete($photoPath);
            }
            throw $e;
        }
    }

    /** @return array{0: User, 1: string} [user, token] */
    public function login(string $phone, string $password): array
    {
        $user = User::where('phone', $phone)->first();

        // Pesan sengaja sama untuk "nomor tidak ada" dan "password salah"
        if (!$user || !Hash::check($password, $user->password)) {
            throw new ApiException('Nomor telepon atau password salah.', 401);
        }

        if ($user->role === 'admin') {
            throw new ApiException('Akun admin tidak bisa login lewat aplikasi.', 403);
        }

        if ($user->account_status !== 'active') {
            throw new ApiException('Akun Anda tidak aktif. Hubungi admin.', 403);
        }

        if ($user->role === 'customer') {
            $this->claimGuestOrders($user);
        } elseif ($user->role === 'mitra' && $user->mitraProfile) {
            Cache::put("mitra:online:{$user->mitraProfile->id}", true, now()->addMinutes(60));
        }

        return [$user, $this->createToken($user)];
    }

    // Klaim pesanan tamu (customer_id NULL) yang nomor HP-nya cocok dengan akun customer.
    // Pesanan yang sudah dimiliki akun lain tidak pernah ditimpa; rating tamu ikut ditautkan.
    private function claimGuestOrders(User $user): void
    {
        if ($user->role !== 'customer') {
            return;
        }

        $phone = PhoneNormalizer::normalize($user->phone);
        if ($phone === null || $phone === '') {
            return;
        }

        DB::transaction(function () use ($user, $phone) {
            $claimedOrderIds = Order::whereNull('customer_id')
                ->where('customer_phone', $phone)
                ->pluck('id')
                ->all();

            if ($claimedOrderIds === []) {
                return;
            }

            Order::whereIn('id', $claimedOrderIds)
                ->whereNull('customer_id')
                ->update(['customer_id' => $user->id]);

            Rating::whereIn('order_id', $claimedOrderIds)
                ->whereNull('customer_id')
                ->update(['customer_id' => $user->id]);
        });
    }

    private function createToken(User $user): string
    {
        return $user->createToken('mobile')->plainTextToken;
    }
}