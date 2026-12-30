import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../../auth/logic/auth_provider.dart';
import '../data/cat_social_models.dart';
import '../logic/cat_social_provider.dart';
import 'social_widgets.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final _contentController = TextEditingController();
  final _catSearchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  bool _showCatalogPicker = false;
  String? _selectedLocation;
  String? _selectedCatId;
  bool _tagUnregisteredCat = false;
  String _catSearch = '';

  String? _localImagePath;
  List<int>? _localImageBytes;
  String? _localImageName;
  String? _photoSourceLabel;

  /// Daftar lokasi umum kampus Telkom University Bandung (berdasarkan denah resmi & singkatan populer).
  static const List<String> _teluLocations = [
    'TULT (Landmark Tower)',
    'GKU (Gd. Tokong Nanas)',
    'Cacuk (Grha Wiyata Cacuk)',
    'FIK (Gd. Sebatik)',
    'FIT (Gd. Selaru)',
    'FEB (Gd. Miossu & Maratua)',
    'FKS (Gd. Kawalusu & Intata)',
    'MSU (Masjid Syamsul Ulum)',
    'Open Library',
    'Danau Situ Techno',
    'Gedung Bangkit (Rektorat)',
    'Kantin TULT',
    'Kantin Teknik',
    'Kantin Dekanat',
    'Asrama Putra',
    'Asrama Putri',
    'Student Center',
    'GSG (Gd. Serba Guna)',
    'Sport Center',
    'BTP (Bandung Techno Park)',
    'TUCH (Convention Center)',
  ];

  @override
  void dispose() {
    _contentController.dispose();
    _catSearchController.dispose();
    super.dispose();
  }

  Future<void> _pickFromDevice(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        final bytes = kIsWeb ? await picked.readAsBytes() : null;
        if (!mounted) return;
        setState(() {
          _localImagePath = picked.path;
          _localImageBytes = bytes;
          _localImageName = picked.name;
          _photoSourceLabel = source == ImageSource.camera ? 'Kamera' : 'Galeri';
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              source == ImageSource.camera
                  ? 'Tidak dapat mengakses kamera perangkat.'
                  : 'Tidak dapat membuka galeri perangkat.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    final text = _contentController.text.trim();
    final hasPhoto = _localImagePath != null;
    if (text.isEmpty && !hasPhoto) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis cerita atau lampirkan foto kucing terlebih dahulu.')),
      );
      return;
    }

    final social = context.read<CatSocialProvider>();
    final userName = context.read<AuthProvider>().user?.name ?? 'Budi Mahasiswa';

    final ok = await social.createPost(
      content: text.isEmpty ? 'Foto kucing kampus hari ini.' : text,
      catId: _selectedCatId,
      isUnregisteredCat: _selectedCatId == null && _tagUnregisteredCat,
      spotText: _selectedLocation,
      localImagePath: _localImagePath,
      localImageBytes: _localImageBytes,
      localImageName: _localImageName,
      authorName: userName,
    );

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Postingan berhasil dipublikasikan ke Timeline.')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/social');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final social = context.watch<CatSocialProvider>();
    final user = context.watch<AuthProvider>().user;
    final userName = user?.name ?? 'Budi Mahasiswa';
    final hasPhoto = _localImagePath != null;
    final hasContent = _contentController.text.trim().isNotEmpty || hasPhoto;
    final taggedCat = _selectedCatId != null ? social.catalogCatById(_selectedCatId!) : null;
    final hasTaggedCat = taggedCat != null || _tagUnregisteredCat;

    final query = _catSearch.trim().toLowerCase();
    final filteredCats = social.allCatalogCats.where((cat) {
      if (query.isEmpty) return true;
      return cat.name.toLowerCase().contains(query) ||
          cat.zoneName.toLowerCase().contains(query) ||
          cat.furColor.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: MeowStyle.background,
      appBar: AppBar(
        backgroundColor: MeowStyle.background.withValues(alpha: .95),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/social'),
        ),
        title: const Text('Buat Postingan'),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: hasContent ? MeowStyle.orange : MeowStyle.lilac,
                foregroundColor: hasContent ? Colors.white : MeowStyle.brown,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: const StadiumBorder(),
              ),
              onPressed: social.isSubmitting ? null : _submit,
              child: social.isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'Posting',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFE7D9),
              MeowStyle.background,
              Color(0xFFE5F8F0),
              MeowStyle.background,
            ],
            stops: [0, .35, .7, 1],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: MeowPage.scrollPadding(context, top: 8, bottom: 24),
                children: [
                  // Main Twitter/X-style Compose Box (Focus on Caption + Native Pickers)
                  GlassCard(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SocialAvatarBubble(
                              name: userName,
                              avatarUrl: user?.avatarUrl,
                              size: 40,
                              backgroundColor: const Color(0xFF4388E8),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userName,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: MeowStyle.brown,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _contentController,
                                    minLines: 4,
                                    maxLines: 10,
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.45,
                                      color: MeowStyle.ink,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Apa cerita kucing kampus hari ini?',
                                      hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                  if (_selectedLocation != null || hasTaggedCat) ...[
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        if (_selectedLocation != null)
                                          _removableBadge(
                                            icon: Icons.place_outlined,
                                            label: _selectedLocation!,
                                            bgColor: const Color(0xFFFFF5EE),
                                            fgColor: MeowStyle.orangeDark,
                                            borderColor: MeowStyle.peach,
                                            onRemove: () => setState(() => _selectedLocation = null),
                                          ),
                                        if (taggedCat != null)
                                          _removableCatChip(taggedCat),
                                        if (taggedCat == null && _tagUnregisteredCat)
                                          _removableBadge(
                                            icon: Icons.local_offer_outlined,
                                            label: 'Tanpa Kalung · Belum Terdaftar',
                                            bgColor: MeowStyle.lavender,
                                            fgColor: MeowStyle.brown,
                                            borderColor: MeowStyle.lilac,
                                            onRemove: () => setState(() => _tagUnregisteredCat = false),
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (hasPhoto) ...[
                                    const SizedBox(height: 12),
                                    Stack(
                                      children: [
                                        SocialPhotoBox(
                                          localImagePath: _localImagePath,
                                          height: 190,
                                          borderRadius: 18,
                                        ),
                                        if (_photoSourceLabel != null)
                                          Positioned(
                                            top: 10,
                                            left: 10,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: .6),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                _photoSourceLabel!,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(20),
                                            onTap: () => setState(() {
                                              _localImagePath = null;
                                              _localImageBytes = null;
                                              _localImageName = null;
                                              _photoSourceLabel = null;
                                            }),
                                            child: Container(
                                              width: 28,
                                              height: 28,
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: .65),
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.close_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1, color: MeowStyle.lilac),
                        const SizedBox(height: 6),

                        // Compact 4-Icon Action Toolbar: Native Gallery, Native Camera, Location Dropdown, Tag Catalog
                        Row(
                          children: [
                            _toolbarIconButton(
                              tooltip: 'Pilih dari Galeri',
                              icon: Icons.photo_library_outlined,
                              active: false,
                              activeBg: MeowStyle.peach,
                              activeFg: MeowStyle.orangeDark,
                              defaultFg: MeowStyle.orange,
                              onPressed: () => _pickFromDevice(ImageSource.gallery),
                            ),
                            const SizedBox(width: 4),
                            _toolbarIconButton(
                              tooltip: 'Ambil Foto Kamera',
                              icon: Icons.photo_camera_outlined,
                              active: false,
                              activeBg: MeowStyle.peach,
                              activeFg: MeowStyle.orangeDark,
                              defaultFg: MeowStyle.orange,
                              onPressed: () => _pickFromDevice(ImageSource.camera),
                            ),
                            const SizedBox(width: 4),
                            // Location Dropdown
                            PopupMenuButton<String>(
                              tooltip: 'Lokasi Tel-U Bandung',
                              color: Colors.white,
                              surfaceTintColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              onSelected: (value) {
                                setState(() {
                                  _selectedLocation = value == '__clear__' ? null : value;
                                });
                              },
                              itemBuilder: (_) => [
                                if (_selectedLocation != null)
                                  const PopupMenuItem<String>(
                                    value: '__clear__',
                                    child: Text(
                                      'Hapus Lokasi',
                                      style: TextStyle(
                                        color: MeowStyle.danger,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                for (final loc in _teluLocations)
                                  PopupMenuItem<String>(
                                    value: loc,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            loc,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: _selectedLocation == loc
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: _selectedLocation == loc
                                                  ? MeowStyle.orangeDark
                                                  : MeowStyle.ink,
                                            ),
                                          ),
                                        ),
                                        if (_selectedLocation == loc)
                                          const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: MeowStyle.orange,
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                              child: Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: _selectedLocation != null
                                      ? MeowStyle.peach
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.place_outlined,
                                      size: 20,
                                      color: _selectedLocation != null
                                          ? MeowStyle.orangeDark
                                          : MeowStyle.orange,
                                    ),
                                    const SizedBox(width: 4),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 115),
                                      child: Text(
                                        _selectedLocation != null
                                            ? _selectedLocation!.split(' (').first
                                            : 'Lokasi',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _selectedLocation != null
                                              ? MeowStyle.orangeDark
                                              : MeowStyle.orange,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: _selectedLocation != null
                                          ? MeowStyle.orangeDark
                                          : MeowStyle.orange,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            _toolbarIconButton(
                              tooltip: 'Tag Kucing Katalog Official',
                              icon: Icons.local_offer_outlined,
                              active: _showCatalogPicker || hasTaggedCat,
                              activeBg: const Color(0xFFE5F8F5),
                              activeFg: MeowStyle.green,
                              defaultFg: MeowStyle.teal,
                              onPressed: () => setState(
                                () => _showCatalogPicker = !_showCatalogPicker,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Expandable Panel ONLY for Visual Tag Catalog
                  if (_showCatalogPicker) ...[
                    const SizedBox(height: 12),
                    _buildCatalogTab(filteredCats),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolbarIconButton({
    required String tooltip,
    required IconData icon,
    required bool active,
    required Color activeBg,
    required Color activeFg,
    required Color defaultFg,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: active ? activeBg : Colors.transparent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 21, color: active ? activeFg : defaultFg),
        ),
      ),
    );
  }

  Widget _removableBadge({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color fgColor,
    required Color borderColor,
    required VoidCallback onRemove,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fgColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fgColor),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onRemove,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 14, color: fgColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _removableCatChip(SocialCatalogCatModel cat) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F8F5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MeowStyle.teal.withValues(alpha: .4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SocialPhotoBox(
            imageUrl: cat.photoUrl,
            assetImage: cat.assetImage,
            width: 22,
            height: 22,
            borderRadius: 11,
          ),
          const SizedBox(width: 6),
          Text(
            cat.name,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: MeowStyle.green,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _selectedCatId = null),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 14, color: MeowStyle.green),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogTab(List<SocialCatalogCatModel> filteredCats) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Tag Kucing Katalog Official',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _showCatalogPicker = false),
                child: const Text('Selesai'),
              ),
            ],
          ),
          const Text(
            'Pilih dari kartu bergambar sesuai Katalog Official.',
            style: TextStyle(fontSize: 11.5, color: MeowStyle.brown),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _catSearchController,
            onChanged: (v) => setState(() => _catSearch = v),
            decoration: const InputDecoration(
              hintText: 'Cari nama, warna, atau zona kucing...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          _selectableOptionCard(
            selected: _selectedCatId == null && _tagUnregisteredCat,
            onTap: () => setState(() {
              _selectedCatId = null;
              _tagUnregisteredCat = true;
            }),
            leading: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: MeowStyle.lavender,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.pets_rounded, color: MeowStyle.brown),
            ),
            title: 'Tanpa Kalung / Belum Terdaftar',
            subtitle: 'Gunakan opsi ini jika kucing belum ada di Katalog Official',
          ),
          const SizedBox(height: 8),
          for (final cat in filteredCats) ...[
            _selectableOptionCard(
              selected: _selectedCatId == cat.id,
              onTap: () => setState(() {
                _selectedCatId = cat.id;
                _tagUnregisteredCat = false;
              }),
              leading: SocialPhotoBox(
                imageUrl: cat.photoUrl,
                assetImage: cat.assetImage,
                width: 52,
                height: 52,
                borderRadius: 14,
              ),
              title: cat.name,
              subtitle: 'Warna ${cat.furColor} · Pola ${cat.furPattern} · Zona ${cat.zoneName}',
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _selectableOptionCard({
    required bool selected,
    required VoidCallback onTap,
    required Widget leading,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF5EE) : MeowStyle.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? MeowStyle.orange : MeowStyle.lilac,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: MeowStyle.brown),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? MeowStyle.orange : MeowStyle.brown.withValues(alpha: .4),
            ),
          ],
        ),
      ),
    );
  }
}
