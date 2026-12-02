<?php

namespace App\Http\Controllers\Admin;

use App\Models\OrderAddon;
use App\Models\OrderServiceLine;
use App\Models\PropertySize;
use App\Models\PropertyType;
use App\Models\Service;
use App\Models\ServiceCategory;
use App\Models\ServicePrice;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

// Pengelolaan Jasa sekaligus harga per ukuran properti (A-4: ubah harga langsung lewat form admin).
class ServiceController extends MasterController
{
    protected function modelClass(): string
    {
        return Service::class;
    }

    protected function routeBase(): string
    {
        return 'admin.services';
    }

    protected function title(): string
    {
        return 'Jasa';
    }

    protected function query(): Builder
    {
        return Service::with([
            'category',
            'prices' => fn($q) => $q->where('is_active', true),
        ]);
    }

    protected function headers(): array
    {
        return ['Nama jasa', 'Kategori', 'Durasi (menit)', 'Harga'];
    }

    protected function cells(Model $row): array
    {
        /** @var Service $row */
        $activePrices = $row->prices->where('is_active', true);

        if ($activePrices->isEmpty()) {
            $hargaCell = [
                'type' => 'price_summary',
                'empty' => true,
                'text' => 'Belum diatur',
                'sub' => null,
            ];
        } else {
            $min = (int) $activePrices->min('price');
            $max = (int) $activePrices->max('price');
            $count = $activePrices->count();
            $range = $min === $max
                ? 'Rp ' . number_format($min, 0, ',', '.')
                : 'Rp ' . number_format($min, 0, ',', '.') . ' – Rp ' . number_format($max, 0, ',', '.');

            $hargaCell = [
                'type' => 'price_summary',
                'empty' => false,
                'text' => $range,
                'sub' => "({$count} ukuran)",
            ];
        }

        return [
            $row->service_name,
            $row->category->category_name,
            $row->duration_minutes ?? '-',
            $hargaCell,
        ];
    }

    protected function fields(): array
    {
        $kategori = ServiceCategory::orderBy('id')->get()
            ->mapWithKeys(fn($c) => [$c->id => $c->category_name . ($c->is_active ? '' : ' (nonaktif)')])
            ->all();

        return [
            ['name' => 'category_id', 'label' => 'Kategori', 'type' => 'select', 'required' => true, 'options' => $kategori],
            ['name' => 'service_name', 'label' => 'Nama jasa', 'type' => 'text', 'required' => true],
            ['name' => 'description', 'label' => 'Deskripsi', 'type' => 'textarea'],
            [
                'name' => 'duration_minutes',
                'label' => 'Durasi (menit)',
                'type' => 'number',
                'step' => '1',
                'help' => 'Boleh dikosongkan (dianggap 120 menit). Isi 15 sampai 480.',
            ],
        ];
    }

    protected function rules(Request $request, ?int $id): array
    {
        return [
            'category_id' => ['required', 'integer', 'exists:service_categories,id'],
            'service_name' => ['required', 'string', 'max:100', Rule::unique('services', 'service_name')->ignore($id)],
            'description' => ['nullable', 'string', 'max:1000'],
            'duration_minutes' => ['nullable', 'integer', 'between:15,480'],
            'prices' => ['nullable', 'array'],
            'prices.*' => ['nullable', 'integer', 'between:1,100000000'],
        ];
    }

    protected function messages(): array
    {
        return [
            'prices.*.integer' => 'Harga ukuran properti harus berupa angka bulat (Rupiah).',
            'prices.*.between' => 'Harga ukuran properti harus antara Rp 1 sampai Rp 100.000.000.',
        ];
    }

    public function create(): View
    {
        return $this->serviceFormView(null);
    }

    public function edit(int $id): View
    {
        $service = Service::with('prices')->findOrFail($id);

        return $this->serviceFormView($service);
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $request->validate(
            $this->rules($request, null),
            $this->allMessages(),
            $this->attributeNames()
        );

        DB::transaction(function () use ($data) {
            $service = Service::create([
                'category_id' => $data['category_id'],
                'service_name' => $data['service_name'],
                'description' => $data['description'] ?? null,
                'duration_minutes' => $data['duration_minutes'] ?? null,
                'is_active' => true,
            ]);

            $this->syncPrices($service, $data['prices'] ?? []);
        });

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} dan harganya berhasil ditambahkan.");
    }

    public function update(Request $request, int $id): RedirectResponse
    {
        $service = Service::findOrFail($id);

        $data = $request->validate(
            $this->rules($request, $id),
            $this->allMessages(),
            $this->attributeNames()
        );

        DB::transaction(function () use ($service, $data) {
            $service->update([
                'category_id' => $data['category_id'],
                'service_name' => $data['service_name'],
                'description' => $data['description'] ?? null,
                'duration_minutes' => $data['duration_minutes'] ?? null,
            ]);

            if (array_key_exists('prices', $data)) {
                $this->syncPrices($service, $data['prices'] ?? []);
            }
        });

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} dan harganya berhasil diperbarui.");
    }

    // Hapus aman (B-12): tolak jika jasa sudah pernah dipakai pada pesanan.
    public function destroy(int $id): RedirectResponse
    {
        $service = Service::findOrFail($id);

        $addonIds = $service->addons()->pluck('id');
        $addonDipakai = $addonIds->isNotEmpty()
            && OrderAddon::whereIn('service_addon_id', $addonIds)->exists();

        $dipakaiMultiJasa = OrderServiceLine::where('service_id', $service->id)->exists();

        if ($service->orders()->exists() || $addonDipakai || $dipakaiMultiJasa) {
            return redirect()->route($this->routeBase() . '.index')
                ->with('error', 'Jasa sudah pernah digunakan pada pesanan sehingga tidak dapat dihapus. Gunakan tombol Nonaktifkan.');
        }

        DB::transaction(function () use ($service) {
            $service->prices()->delete();
            $service->addons()->delete();
            $service->mitras()->detach();
            $service->delete();
        });

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} berhasil dihapus.");
    }

    private function serviceFormView(?Service $service): View
    {
        $categories = ServiceCategory::orderBy('id')->get()
            ->mapWithKeys(fn($c) => [$c->id => $c->category_name . ($c->is_active ? '' : ' (nonaktif)')])
            ->all();

        $propertyTypes = PropertyType::where('is_active', true)
            ->with(['sizes' => fn($q) => $q->where('is_active', true)->orderBy('id')])
            ->orderBy('id')
            ->get()
            ->filter(fn($type) => $type->sizes->isNotEmpty())
            ->values();

        $existingPrices = $service
            ? $service->prices
                ->where('is_active', true)
                ->mapWithKeys(fn($p) => [$p->property_size_id => (int) $p->price])
                ->all()
            : [];

        return view('admin.services.form', [
            'title' => $this->title(),
            'routeBase' => $this->routeBase(),
            'row' => $service,
            'categories' => $categories,
            'propertyTypes' => $propertyTypes,
            'existingPrices' => $existingPrices,
        ]);
    }

    // Sinkronkan harga per ukuran properti secara atomik di dalam transaksi.
    private function syncPrices(Service $service, array $submittedPrices): void
    {
        if (empty($submittedPrices)) {
            return;
        }

        $validSizeIds = PropertySize::whereIn('id', array_keys($submittedPrices))
            ->pluck('id')
            ->all();

        foreach ($validSizeIds as $sizeId) {
            $raw = $submittedPrices[$sizeId] ?? null;

            if ($raw !== null && $raw !== '' && (int) $raw > 0) {
                ServicePrice::updateOrCreate(
                    [
                        'service_id' => $service->id,
                        'property_size_id' => $sizeId,
                    ],
                    [
                        'price' => (int) $raw,
                        'is_active' => true,
                    ]
                );
                continue;
            }

            $existing = ServicePrice::where('service_id', $service->id)
                ->where('property_size_id', $sizeId)
                ->first();

            if (!$existing) {
                continue;
            }

            // Jika kombinasi ini sudah pernah dipakai transaksi, nonaktifkan (B-12); jika belum, hapus bersih.
            $dipakaiOrder = $service->orders()->where('property_size_id', $sizeId)->exists();
            if ($dipakaiOrder) {
                $existing->update(['is_active' => false]);
            } else {
                $existing->delete();
            }
        }
    }
}
