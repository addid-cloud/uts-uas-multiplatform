import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../db/database_helper.dart';
import '../models/note.dart';
import '../services/device_capability_service.dart';
import '../services/local_notification_service.dart';
import '../services/map_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class NoteFormScreen extends StatefulWidget {
  final Note? note;
  final Future<void> Function(Note note)? onSave;
  final DeviceCapabilityClient? deviceService;
  final bool? autoAttachLocation;
  final LocalNotificationClient? notificationService;
  final MapService? mapService;

  const NoteFormScreen({
    super.key,
    this.note,
    this.onSave,
    this.deviceService,
    this.autoAttachLocation,
    this.notificationService,
    this.mapService,
  });

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.note?.title);
  late final _content = TextEditingController(text: widget.note?.content);
  bool _saving = false;
  bool _allowPop = false;
  bool _pickingMedia = false;
  bool _fetchingLocation = false;
  late String _category = widget.note?.category ?? Note.categories.first;
  late int _colorIndex =
      (widget.note?.colorIndex ?? 0) % AppTheme.noteColors.length;
  late bool _isPinned = widget.note?.isPinned ?? false;
  late String? _imagePath = widget.note?.imagePath;
  late double? _latitude = widget.note?.latitude;
  late double? _longitude = widget.note?.longitude;
  late String? _locationLabel = widget.note?.locationLabel;
  final List<String> _unsavedCapturedImages = [];

  DeviceCapabilityClient get _device =>
      widget.deviceService ?? DeviceCapabilityService.instance;

  LocalNotificationClient get _notifications =>
      widget.notificationService ?? LocalNotificationService.instance;

  MapService get _maps => widget.mapService ?? MapService.instance;

  bool get _busy => _saving || _pickingMedia || _fetchingLocation;

  bool get _hasImage => _imagePath != null && _imagePath!.trim().isNotEmpty;

  bool get _hasLocation => _latitude != null && _longitude != null;

  bool get _dirty =>
      _title.text != (widget.note?.title ?? '') ||
      _content.text != (widget.note?.content ?? '') ||
      _category != (widget.note?.category ?? Note.categories.first) ||
      _colorIndex != (widget.note?.colorIndex ?? 0) ||
      _isPinned != (widget.note?.isPinned ?? false) ||
      _imagePath != widget.note?.imagePath ||
      _latitude != widget.note?.latitude ||
      _longitude != widget.note?.longitude;

  @override
  void initState() {
    super.initState();
    if (widget.note == null) {
      _maybeAutoAttachLocation();
    }
  }

  Future<void> _maybeAutoAttachLocation() async {
    if (widget.autoAttachLocation == false) return;
    bool enabled = widget.autoAttachLocation ?? false;
    if (widget.autoAttachLocation == null) {
      try {
        enabled = await SettingsService.isAutoAttachLocation();
      } catch (_) {
        enabled = false;
      }
    }
    if (!enabled || !mounted || _hasLocation) return;
    await _captureLocation(silentOnError: true);
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_busy) return;
    setState(() => _pickingMedia = true);
    try {
      final path = await _device.pickAndSaveImage(source);
      if (!mounted) return;
      setState(() => _pickingMedia = false);
      if (path != null) {
        if (_imagePath != null && _unsavedCapturedImages.contains(_imagePath)) {
          unawaited(_device.deleteLocalImage(_imagePath));
          _unsavedCapturedImages.remove(_imagePath);
        }
        _unsavedCapturedImages.add(path);
        setState(() => _imagePath = path);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(
                source == ImageSource.camera
                    ? 'Foto dari kamera berhasil dilampirkan'
                    : 'Foto dari galeri berhasil dilampirkan',
              ),
            ),
          );
      }
    } on DeviceCapabilityException catch (error) {
      if (!mounted) return;
      setState(() => _pickingMedia = false);
      await _showDeviceErrorDialog(error, onRetry: () => _pickImage(source));
    } catch (error) {
      if (!mounted) return;
      setState(() => _pickingMedia = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil gambar: $error')));
    } finally {
      if (mounted && _pickingMedia) setState(() => _pickingMedia = false);
    }
  }

  Future<void> _captureLocation({bool silentOnError = false}) async {
    if (_busy) return;
    setState(() => _fetchingLocation = true);
    try {
      final result = await _device.captureCurrentLocation();
      if (!mounted) return;
      setState(() {
        _fetchingLocation = false;
        _latitude = result.latitude;
        _longitude = result.longitude;
        _locationLabel = result.label;
      });
      if (!silentOnError) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 2),
              content: Text('Lokasi GPS berhasil disematkan'),
            ),
          );
      }
    } on DeviceCapabilityException catch (error) {
      if (!mounted) return;
      setState(() => _fetchingLocation = false);
      if (silentOnError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${error.title}: ${error.message}')),
        );
      } else {
        await _showDeviceErrorDialog(error, onRetry: () => _captureLocation());
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _fetchingLocation = false);
      if (!silentOnError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil lokasi GPS: $error')),
        );
      }
    } finally {
      if (mounted && _fetchingLocation) {
        setState(() => _fetchingLocation = false);
      }
    }
  }

  Future<void> _showDeviceErrorDialog(
    DeviceCapabilityException error, {
    VoidCallback? onRetry,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          error.type == DeviceIssueType.serviceDisabled
              ? Icons.location_off_rounded
              : error.type == DeviceIssueType.permissionDenied ||
                    error.type == DeviceIssueType.permissionPermanentlyDenied
              ? Icons.gpp_maybe_outlined
              : Icons.error_outline_rounded,
        ),
        title: Text(error.title),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          if (error.canOpenAppSettings)
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _device.openAppSettings();
              },
              child: const Text('Buka Pengaturan'),
            )
          else if (error.canOpenLocationSettings)
            FilledButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _device.openLocationSettings();
              },
              child: const Text('Aktifkan GPS'),
            )
          else if (onRetry != null)
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onRetry();
              },
              child: const Text('Coba lagi'),
            ),
        ],
      ),
    );
  }

  void _removeImage() {
    if (_imagePath != null && _unsavedCapturedImages.contains(_imagePath)) {
      unawaited(_device.deleteLocalImage(_imagePath));
      _unsavedCapturedImages.remove(_imagePath);
    }
    setState(() => _imagePath = null);
  }

  void _removeLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationLabel = null;
    });
  }

  Future<void> _openLocationMap() async {
    if (!_hasLocation) return;
    try {
      final opened = await _maps.openLocation(_latitude!, _longitude!);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Peta tidak dapat dibuka saat ini.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal membuka peta: $error')));
      }
    }
  }

  Future<void> _showImagePreview() async {
    if (!_hasImage) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: _buildImageWidget(_imagePath!, fit: BoxFit.contain),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pratinjau lampiran foto',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(String path, {BoxFit fit = BoxFit.cover}) {
    final colors = Theme.of(context).colorScheme;
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (context, error, stackTrace) => Container(
        color: colors.surfaceContainerHighest,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.image_outlined, color: colors.primary, size: 28),
            const SizedBox(height: 4),
            Text(
              pBasename(path),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  static String pBasename(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    final idx = normalized.lastIndexOf('/');
    return idx >= 0 ? normalized.substring(idx + 1) : normalized;
  }

  Future<void> _showOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Atur catatan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 20),
                const Text('Kategori'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: Note.categories
                      .map(
                        (category) => ChoiceChip(
                          label: Text(category),
                          selected: _category == category,
                          onSelected: (_) {
                            setState(() => _category = category);
                            updateSheet(() {});
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 20),
                const Text('Warna kartu'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  children: List.generate(
                    AppTheme.noteColors.length,
                    (index) => Tooltip(
                      message: AppTheme.colorNames[index],
                      child: Semantics(
                        selected: _colorIndex == index,
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            setState(() => _colorIndex = index);
                            updateSheet(() {});
                          },
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppTheme.noteColors[index],
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _colorIndex == index
                                    ? AppTheme.green
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: _colorIndex == index
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: AppTheme.green,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sematkan catatan'),
                  subtitle: const Text('Selalu tampil di bagian atas koleksi'),
                  value: _isPinned,
                  onChanged: (value) {
                    setState(() => _isPinned = value);
                    updateSheet(() {});
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _requestLeave() async {
    if (_busy) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tinggalkan catatan?'),
        content: const Text(
          'Perubahanmu belum disimpan. Tetap menulis atau tinggalkan perubahan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tetap menulis'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Tinggalkan'),
          ),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    for (final path in _unsavedCapturedImages) {
      unawaited(_device.deleteLocalImage(path));
    }
    _unsavedCapturedImages.clear();
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  /// Menyimpan (insert/update) catatan beserta lampiran foto & lokasi ke SQLite secara asinkron.
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final note = Note(
      id: widget.note?.id,
      title: _title.text.trim(),
      content: _content.text.trim(),
      createdAt: widget.note?.createdAt,
      category: _category,
      colorIndex: _colorIndex,
      isPinned: _isPinned,
      imagePath: _imagePath,
      latitude: _latitude,
      longitude: _longitude,
      locationLabel: _locationLabel,
    );
    try {
      final onSave = widget.onSave;
      if (onSave != null) {
        await onSave(note).timeout(const Duration(seconds: 15));
      } else if (widget.note == null) {
        await DatabaseHelper.instance
            .insert(note)
            .timeout(const Duration(seconds: 15));
      } else {
        await DatabaseHelper.instance
            .update(note)
            .timeout(const Duration(seconds: 15));
      }
    } on Exception catch (error, stackTrace) {
      debugPrint('Gagal menyimpan catatan: $error\n$stackTrace');
      if (!mounted) return;
      setState(() => _saving = false);
      final message = error is TimeoutException
          ? 'Penyimpanan terlalu lama. Kembali ke daftar untuk memeriksa catatan.'
          : 'Gagal menyimpan catatan: $error';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    final previousImage = widget.note?.imagePath;
    if (previousImage != null && previousImage != _imagePath) {
      unawaited(_device.deleteLocalImage(previousImage));
    }
    _unsavedCapturedImages.clear();

    try {
      await _notifications.noteSaved(note.title);
    } catch (error, stackTrace) {
      debugPrint(
        'Catatan tersimpan, tetapi notifikasi gagal: $error\n$stackTrace',
      );
    }

    if (!mounted) return;
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final words = _content.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
    final minFormHeight = (_hasImage && _hasLocation)
        ? 670.0
        : (_hasImage || _hasLocation)
        ? 590.0
        : 510.0;
    return PopScope(
      canPop: _allowPop || (!_dirty && !_busy),
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _requestLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.note == null ? 'Catatan Baru' : 'Edit Catatan',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: 'Atur catatan',
              onPressed: _busy ? null : _showOptions,
              icon: Icon(Icons.tune_rounded, color: colors.primary),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    child: SizedBox(
                      height: math.max(minFormHeight, constraints.maxHeight),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 8,
                                    color: colors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _isPinned
                                          ? '$_category · Disematkan'
                                          : _category,
                                      style: TextStyle(
                                        color: colors.onSurfaceVariant,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$words kata',
                                    style: TextStyle(
                                      color: colors.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color:
                                      (Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppTheme.darkNoteColors
                                      : AppTheme.noteColors)[_colorIndex],
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: colors.outlineVariant.withValues(
                                      alpha: .5,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    TextFormField(
                                      controller: _title,
                                      enabled: !_saving,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      style: const TextStyle(
                                        fontSize: 27,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -.7,
                                      ),
                                      decoration: const InputDecoration(
                                        filled: false,
                                        hintText: 'Beri judul ceritamu...',
                                        labelText: 'Judul',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                      ),
                                      onChanged: (_) => setState(() {}),
                                      validator: (value) =>
                                          value == null || value.trim().isEmpty
                                          ? 'Judul wajib diisi'
                                          : null,
                                    ),
                                    const Divider(height: 26),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _content,
                                        enabled: !_saving,
                                        maxLines: null,
                                        expands: true,
                                        textAlignVertical:
                                            TextAlignVertical.top,
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          height: 1.8,
                                        ),
                                        decoration: const InputDecoration(
                                          filled: false,
                                          labelText: 'Isi catatan',
                                          hintText:
                                              'Apa yang ada di pikiranmu hari ini?',
                                          alignLabelWithHint: true,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        onChanged: (_) => setState(() {}),
                                        validator: (value) =>
                                            value == null ||
                                                value.trim().isEmpty
                                            ? 'Isi wajib diisi'
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildDeviceToolbar(colors),
                            if (_pickingMedia || _fetchingLocation) ...[
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _pickingMedia
                                          ? 'Memproses foto dari perangkat...'
                                          : 'Mengambil koordinat GPS perangkat...',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.primary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_hasImage) ...[
                              const SizedBox(height: 10),
                              _buildPhotoPreviewCard(colors),
                            ],
                            if (_hasLocation) ...[
                              const SizedBox(height: 8),
                              _buildLocationCard(colors),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Disimpan lokal di perangkatmu',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _busy ? null : _save,
                                icon: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save),
                                label: Text(
                                  _saving ? 'Menyimpan...' : 'Simpan',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeviceToolbar(ColorScheme colors) {
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ActionChip.elevated(
              avatar: const Icon(Icons.photo_camera_outlined, size: 17),
              label: const Text('Kamera'),
              onPressed: _busy ? null : () => _pickImage(ImageSource.camera),
            ),
            const SizedBox(width: 8),
            ActionChip.elevated(
              avatar: const Icon(Icons.photo_library_outlined, size: 17),
              label: const Text('Galeri'),
              onPressed: _busy ? null : () => _pickImage(ImageSource.gallery),
            ),
            const SizedBox(width: 8),
            ActionChip.elevated(
              avatar: Icon(
                _hasLocation
                    ? Icons.location_on_rounded
                    : Icons.my_location_rounded,
                size: 17,
                color: _hasLocation ? colors.primary : null,
              ),
              label: Text(_hasLocation ? 'Perbarui GPS' : 'Lokasi GPS'),
              onPressed: _busy ? null : () => _captureLocation(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoPreviewCard(ColorScheme colors) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _showImagePreview,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: _buildImageWidget(_imagePath!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Foto lampiran',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ketuk untuk melihat pratinjau penuh',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus foto',
                onPressed: _busy ? null : _removeImage,
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLocationCard(ColorScheme colors) {
    final label =
        _locationLabel ??
        'GPS (${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)})';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: .45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_rounded, size: 18, color: colors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Lihat lokasi di peta',
            visualDensity: VisualDensity.compact,
            onPressed: _busy ? null : _openLocationMap,
            icon: const Icon(Icons.map_outlined, size: 19),
          ),
          IconButton(
            tooltip: 'Hapus lokasi',
            visualDensity: VisualDensity.compact,
            onPressed: _busy ? null : _removeLocation,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
