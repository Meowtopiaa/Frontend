import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/meow_style.dart';
import '../../../core/widgets/cat_companion_widget.dart';
import '../../../core/widgets/feature_shortcuts.dart';
import '../../../core/widgets/meow_widgets.dart';
import '../data/feeding_session.dart';
import '../logic/feeding_spot_provider.dart';
import 'scan_spot_page.dart';

class RecordFeedingPage extends StatefulWidget {
  const RecordFeedingPage({super.key});

  @override
  State<RecordFeedingPage> createState() => _RecordFeedingPageState();
}

class _RecordFeedingPageState extends State<RecordFeedingPage> {
  static const _foodQuantities = <(String, String)>[
    ('1 genggam (perkiraan 60 g)', '1 genggam (~60 g)'),
    ('2 genggam (perkiraan 120 g)', '2 genggam (~120 g)'),
    ('1 mangkuk', '1 mangkuk'),
  ];
  static const _waterQuantities = <(String, String)>[
    ('Setengah mangkuk', 'Setengah mangkuk'),
    ('1 mangkuk', '1 mangkuk'),
  ];

  bool _busy = false;
  bool _submitted = false;
  String? _error;
  bool _notesOpen = false;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(
      text: context.read<FeedingSpotProvider>().session?.notes ?? '',
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addPhoto({int? replaceIndex}) async {
    final provider = context.read<FeedingSpotProvider>();
    try {
      var example = false;
      if (provider.isDemo) {
        final choice = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (sheet) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Tambahkan bukti foto',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Ambil langsung dari kamera'),
                  onTap: () => Navigator.pop(sheet, 'camera'),
                ),
                ListTile(
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('Gunakan foto contoh'),
                  subtitle: const Text('Hanya untuk pratinjau lokal'),
                  onTap: () => Navigator.pop(sheet, 'example'),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
        if (choice == null || !mounted) return;
        example = choice == 'example';
      }
      if (example) {
        await provider.addExampleEvidence(replaceIndex: replaceIndex);
      } else {
        if (!mounted) return;
        final photo = await context.push<FeedingEvidence>('/feeding/camera');
        if (photo != null) {
          provider.addEvidence(photo, replaceIndex: replaceIndex);
        }
      }
      if (mounted) setState(() => _error = null);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
      }
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final provider = context.read<FeedingSpotProvider>();
      provider.session?.notes = _notes.text;
      final result = await provider.submitSession();
      _submitted = true;
      if (mounted) context.pushReplacement('/feeding/submission/${result.id}');
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FeedingSpotProvider>();
    final session = provider.session;
    if (session == null) {
      return MeowPage(
        title: 'Catat Pemberian Makan',
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: CatEmptyState(
            title: 'Belum ada sesi aktif',
            subtitle: 'Pindai QR di spot pakan terlebih dahulu.',
            actionLabel: 'Pindai QR Spot',
            onAction: () => context.pushReplacement('/feeding/scan'),
          ),
        ),
      );
    }

    final isWater = session.foodType == 'water';
    final quantities = isWater ? _waterQuantities : _foodQuantities;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && !_submitted) {
          context.read<FeedingSpotProvider>().clearSession();
        }
      },
      child: MeowPage(
      title: 'Catat Pemberian Makan',
      bottom: MeowButton(
        label: session.isExpired
            ? 'Sesi berakhir'
            : provider.isDemo
            ? 'Kirim Bukti · Pratinjau'
            : 'Kirim Bukti',
        busy: _busy,
        icon: Icons.check_rounded,
        onPressed: session.canSubmit && !_busy ? _submit : null,
      ),
      child: ListView(
        padding: MeowPage.scrollPadding(context, top: 4, bottom: 24),
        children: [
          CatSurfaceCard(
            padding: const EdgeInsets.all(15),
            radius: 20,
            elevated: false,
            child: Row(
              children: [
                const FeatureArtwork.custom(
                  icon: Icons.location_on_rounded,
                  color: MeowStyle.orange,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.spot.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: MeowStyle.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        session.spot.locationName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: MeowStyle.brown,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _SessionCountdownPill(
                  session: session,
                  onExpired: () {
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            FeedingError(_error!),
          ],

          if (session.isExpired) ...[
            const SizedBox(height: 12),
            const FeedingError(
              'Sesi berakhir. Pindai ulang QR untuk melanjutkan.',
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.pushReplacement(
                  '/feeding/scan?spot_id=${session.spot.id}',
                ),
                child: const Text('Pindai ulang QR'),
              ),
            ),
          ],

          const SizedBox(height: 14),

          CatSurfaceCard(
            padding: const EdgeInsets.all(16),
            radius: 20,
            elevated: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Foto bukti',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: MeowStyle.ink,
                        ),
                      ),
                    ),
                    MeowPill(
                      '${session.evidence.length}/3 foto',
                      color: session.evidence.isEmpty
                          ? const Color(0xFFF6F2EC)
                          : const Color(0xFFE9F5EC),
                      foreground: session.evidence.isEmpty
                          ? MeowStyle.brown
                          : const Color(0xFF196A3B),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Foto langsung dari kamera, pastikan mangkuk terlihat jelas.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: MeowStyle.brown,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                if (session.evidence.isEmpty)
                  Material(
                    color: const Color(0xFFFFF7F0),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      onTap: session.isExpired ? null : () => _addPhoto(),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        height: 176,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: MeowStyle.orange.withValues(alpha: 0.35),
                            width: 1.3,
                          ),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FeatureArtwork.custom(
                              icon: Icons.add_a_photo_rounded,
                              color: MeowStyle.orange,
                              size: 46,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Ambil foto utama',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: MeowStyle.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      height: 186,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: Image.memory(
                              session.evidence.first.bytes,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x28000000),
                                    Colors.transparent,
                                    Color(0x991E1B18),
                                  ],
                                  stops: [0, 0.5, 1],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 10,
                            left: 10,
                            child: MeowPill(
                              session.evidence.first.isExample
                                  ? 'Foto contoh'
                                  : 'Foto utama',
                              color: Colors.black.withValues(alpha: 0.58),
                              foreground: Colors.white,
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: MeowStyle.orangeDark,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: session.isExpired
                                  ? null
                                  : () => _addPhoto(replaceIndex: 0),
                              icon: const Icon(
                                Icons.camera_alt_outlined,
                                size: 15,
                              ),
                              label: const Text(
                                'Ambil ulang',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var index = 1; index < 3; index++) ...[
                      if (index == 2) const SizedBox(width: 10),
                      Expanded(
                        child: InkWell(
                          onTap: session.isExpired
                              ? null
                              : () => _addPhoto(
                                    replaceIndex: index < session.evidence.length
                                        ? index
                                        : null,
                                  ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 108,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6F1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFEAE0D5),
                              ),
                            ),
                            child: index < session.evidence.length
                                ? Stack(
                                    children: [
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(15),
                                          child: Image.memory(
                                            session.evidence[index].bytes,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 4,
                                        top: 4,
                                        child: Tooltip(
                                          message: 'Hapus foto',
                                          child: Material(
                                            color: Colors.white,
                                            shape: const CircleBorder(),
                                            child: InkWell(
                                              customBorder:
                                                  const CircleBorder(),
                                              onTap: () =>
                                                  provider.removeEvidence(
                                                index,
                                              ),
                                              child: const SizedBox(
                                                width: 28,
                                                height: 28,
                                                child: Icon(
                                                  Icons.close_rounded,
                                                  size: 16,
                                                  color: MeowStyle.ink,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        index == 1
                                            ? Icons.add_a_photo_outlined
                                            : Icons.pets_rounded,
                                        color: MeowStyle.orangeDark,
                                        size: 22,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        index == 1
                                            ? 'Sudut lain'
                                            : 'Foto kucing',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: MeowStyle.ink,
                                        ),
                                      ),
                                      const Text(
                                        'Opsional',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: MeowStyle.brown,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          CatSurfaceCard(
            padding: const EdgeInsets.all(16),
            radius: 20,
            elevated: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Rincian pakan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MeowStyle.ink,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Jenis pakan',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: MeowStyle.brown,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: session.foodType,
                  decoration: InputDecoration(
                    fillColor: const Color(0xFFFAF6F1),
                    filled: true,
                    prefixIcon: Icon(
                      isWater
                          ? Icons.water_drop_outlined
                          : Icons.grain_rounded,
                      color: MeowStyle.orangeDark,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFEBE2D7)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFEBE2D7)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: MeowStyle.orange,
                        width: 1.4,
                      ),
                    ),
                  ),
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: 'dry_food',
                      child: Text(
                        'Dry Food (Pakan Kering)',
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'wet_food',
                      child: Text(
                        'Wet Food (Pakan Basah)',
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'water',
                      child: Text(
                        'Air Minum Bersih',
                        style: TextStyle(fontSize: 13.5),
                      ),
                    ),
                  ],
                  onChanged: session.isExpired
                      ? null
                      : (value) => setState(() {
                          session.foodType = value!;
                          final allowed = value == 'water'
                              ? _waterQuantities
                              : _foodQuantities;
                          if (!allowed.any((e) => e.$1 == session.quantity)) {
                            session.quantity = value == 'water'
                                ? '1 mangkuk'
                                : '2 genggam (perkiraan 120 g)';
                          }
                        }),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Perkiraan takaran',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: MeowStyle.brown,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in quantities)
                      MeowFilterPill(
                        label: entry.$2,
                        selected: session.quantity == entry.$1,
                        onTap: session.isExpired
                            ? () {}
                            : () => setState(() => session.quantity = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Material(
                  color: const Color(0xFFFAF6F1),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => setState(() => _notesOpen = !_notesOpen),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 19,
                            color: MeowStyle.brown,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Tambah catatan kondisi (opsional)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: MeowStyle.ink,
                              ),
                            ),
                          ),
                          Icon(
                            _notesOpen
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            color: MeowStyle.brown,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_notesOpen) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    maxLength: 500,
                    onChanged: (value) => session.notes = value,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFFAF6F1),
                      labelText: 'Catatan lapangan',
                      hintText: 'Contoh: mangkuk sudah dibersihkan.',
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFEBE2D7)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: MeowStyle.orange,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (session.evidence.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Text(
                'Tambahkan minimal satu foto bukti untuk mengirim.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: MeowStyle.brown),
              ),
            ),
        ],
      ),
    ),
    );
  }
}

class _SessionCountdownPill extends StatefulWidget {
  const _SessionCountdownPill({
    required this.session,
    required this.onExpired,
  });

  final FeedingSession session;
  final VoidCallback onExpired;

  @override
  State<_SessionCountdownPill> createState() => _SessionCountdownPillState();
}

class _SessionCountdownPillState extends State<_SessionCountdownPill> {
  Timer? _timer;
  bool _notifiedExpired = false;

  @override
  void initState() {
    super.initState();
    _notifiedExpired = widget.session.isExpired;
    if (!_notifiedExpired) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (widget.session.isExpired) {
          _timer?.cancel();
          if (!_notifiedExpired) {
            _notifiedExpired = true;
            widget.onExpired();
          }
        }
        setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sec = widget.session.remainingFinalizeTime.inSeconds;
    final label =
        '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';
    final expired = widget.session.isExpired;
    return MeowPill(
      label,
      color: expired ? const Color(0xFFFDECEB) : MeowStyle.peach,
      foreground: expired ? const Color(0xFFB72823) : MeowStyle.orangeDark,
      icon: Icons.timer_outlined,
    );
  }
}
