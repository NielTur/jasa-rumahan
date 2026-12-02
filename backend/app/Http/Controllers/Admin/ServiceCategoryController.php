<?php

namespace App\Http\Controllers\Admin;

use App\Models\ServiceCategory;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class ServiceCategoryController extends MasterController
{
    protected function modelClass(): string
    {
        return ServiceCategory::class;
    }

    protected function routeBase(): string
    {
        return 'admin.service-categories';
    }

    protected function title(): string
    {
        return 'Kategori Jasa';
    }

    protected function hasFileUpload(): bool
    {
        return true;
    }

    protected function query(): Builder
    {
        return ServiceCategory::withCount('services');
    }

    protected function headers(): array
    {
        return ['Foto', 'Nama kategori', 'Deskripsi', 'Jumlah jasa'];
    }

    protected function cells(Model $row): array
    {
        /** @var ServiceCategory $row */
        return [
            [
                'type' => 'image',
                'url' => $row->imageUrl(),
                'alt' => $row->category_name,
            ],
            $row->category_name,
            Str::limit((string) $row->description, 60),
            $row->services_count,
        ];
    }

    protected function fields(): array
    {
        return [
            ['name' => 'category_name', 'label' => 'Nama kategori', 'type' => 'text', 'required' => true],
            ['name' => 'description', 'label' => 'Deskripsi', 'type' => 'textarea'],
            [
                'name' => 'photo',
                'label' => 'Foto kategori',
                'type' => 'image',
                'help' => 'Format JPG, PNG, atau WEBP maksimal 2 MB. Ditampilkan di katalog aplikasi Customer.',
            ],
        ];
    }

    protected function formFields(?Model $row): array
    {
        $fields = $this->fields();
        foreach ($fields as &$field) {
            if ($field['name'] === 'photo' && $row instanceof ServiceCategory) {
                $field['current_url'] = $row->imageUrl();
                $field['has_photo'] = !empty($row->image_path);
            }
        }
        unset($field);

        return $fields;
    }

    protected function rules(Request $request, ?int $id): array
    {
        return [
            'category_name' => ['required', 'string', 'max:100', Rule::unique('service_categories', 'category_name')->ignore($id)],
            'description' => ['nullable', 'string', 'max:1000'],
            'photo' => ['nullable', 'image', 'mimes:jpg,jpeg,png,webp', 'max:2048'],
            'remove_photo' => ['nullable', 'boolean'],
        ];
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $request->validate(
            $this->rules($request, null),
            $this->allMessages(),
            $this->attributeNames()
        );

        $imagePath = null;
        if ($request->hasFile('photo')) {
            $imagePath = $request->file('photo')->store('service-categories', 'public');
        }

        ServiceCategory::create([
            'category_name' => $data['category_name'],
            'description' => $data['description'] ?? null,
            'image_path' => $imagePath,
            'is_active' => true,
        ]);

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} berhasil ditambahkan.");
    }

    public function update(Request $request, int $id): RedirectResponse
    {
        $category = ServiceCategory::findOrFail($id);

        $data = $request->validate(
            $this->rules($request, $id),
            $this->allMessages(),
            $this->attributeNames()
        );

        $imagePath = $category->image_path;

        if ($request->hasFile('photo')) {
            $newPath = $request->file('photo')->store('service-categories', 'public');
            $this->deleteStoredPhotoIfUnused($imagePath, $category->id);
            $imagePath = $newPath;
        } elseif ($request->boolean('remove_photo') && $imagePath) {
            $this->deleteStoredPhotoIfUnused($imagePath, $category->id);
            $imagePath = null;
        }

        $category->update([
            'category_name' => $data['category_name'],
            'description' => $data['description'] ?? null,
            'image_path' => $imagePath,
        ]);

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} berhasil diperbarui.");
    }

    // Hapus aman (B-12): tolak jika kategori masih memiliki jasa terkait.
    public function destroy(int $id): RedirectResponse
    {
        $category = ServiceCategory::findOrFail($id);

        if ($category->services()->exists()) {
            return redirect()->route($this->routeBase() . '.index')
                ->with('error', 'Kategori masih memiliki jasa terkait. Hapus jasa terlebih dahulu atau gunakan tombol Nonaktifkan.');
        }

        $oldPath = $category->image_path;
        $category->delete();
        $this->deleteStoredPhotoIfUnused($oldPath, $id);

        return redirect()->route($this->routeBase() . '.index')
            ->with('success', "Data {$this->title()} berhasil dihapus.");
    }

    // Jangan hapus file foto bawaan seeder atau file yang masih dipakai kategori lain.
    private function deleteStoredPhotoIfUnused(?string $path, int $ignoreCategoryId): void
    {
        if (!$path || in_array($path, ServiceCategory::DEFAULT_IMAGES, true)) {
            return;
        }

        $masihDipakai = ServiceCategory::where('image_path', $path)
            ->where('id', '!=', $ignoreCategoryId)
            ->exists();

        if (!$masihDipakai && Storage::disk('public')->exists($path)) {
            Storage::disk('public')->delete($path);
        }
    }
}
