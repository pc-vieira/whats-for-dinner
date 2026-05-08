import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/scanned_item.dart';
import '../models/food.dart';
import '../services/receipt_scan_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/ocr_service.dart';
import '../services/receipt_parser_service.dart';

/// Scanning mode selected by the user.
enum _ScanMode { barcode, receipt }

/// Dual-mode food scanning screen.
///
/// Modes:
///   • **Barcode** – live scanner reads barcodes via Open Food Facts.
///   • **Receipt** – captures a still photo and runs on-device OCR
///     to extract grocery items from a printed receipt.
///
/// Both modes feed items into the same review/confirm flow before
/// saving to the user's Firestore pantry.
///
/// Usage:
/// ```dart
/// Navigator.of(context).push(
///   MaterialPageRoute(builder: (_) => const ScanReceiptScreen()),
/// );
/// ```
class ScanReceiptScreen extends StatefulWidget {
  final BarcodeLookupService? lookupService;

  const ScanReceiptScreen({super.key, this.lookupService});

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  // ── Services ───────────────────────────────────────────────────
  late final BarcodeLookupService _lookupService;
  final _firestoreService = FirestoreService();
  final _authService = AuthService();

  // ── Scan mode ──────────────────────────────────────────────────
  _ScanMode _scanMode = _ScanMode.barcode;

  // ── Barcode scanner ────────────────────────────────────────────
  MobileScannerController? _scannerController;

  // ── Receipt / OCR camera ───────────────────────────────────────
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isProcessingOcr = false;
  bool _isFlashOn = false;
  double _receiptViewfinderWScale = 1.0;
  double _receiptViewfinderHScale = 1.0;
  final _picker = ImagePicker();
  final _ocrService = OcrService();
  final _parserService = ReceiptParserService();

  // ── State ──────────────────────────────────────────────────────
  final List<ScannedItem> _scannedItems = [];

  /// Barcodes currently locked (being looked up or in cooldown).
  /// Prevents the scanner from re-triggering the same barcode
  /// dozens of times per second.
  final Set<String> _lockedBarcodes = {};
  bool _showConfirmation = false;
  bool _isSaving = false;
  String? _lastLookupStatus; // brief status message shown on scanner
  Timer? _statusClearTimer;

  @override
  void initState() {
    super.initState();
    _lookupService = widget.lookupService ?? OpenFoodFactsService();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  /// Lazily initialises the still-camera used in Receipt mode.
  /// Called the first time the user switches to Receipt mode.
  Future<void> _initCamera() async {
    if (_isCameraReady) return;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty || !mounted) return;
      final controller = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _cameraController = controller;
        _isCameraReady = true;
      });
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _cameraController?.dispose();
    _statusClearTimer?.cancel();
    _ocrService.close();
    super.dispose();
  }

  // ─────────────────────────────────────────── Barcode handling ──
  void _onBarcodeDetected(BarcodeCapture capture) async {
    if (_showConfirmation || _scanMode != _ScanMode.barcode) return;

    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null || value.isEmpty) continue;

      // Skip barcodes that are currently locked (being processed / in cooldown)
      if (_lockedBarcodes.contains(value)) continue;
      _lockedBarcodes.add(value);

      try {
        // Already scanned this barcode? → silently ignore
        if (_scannedItems.any((i) => i.barcode == value)) {
          break;
        }

        _updateLookupStatus('Looking up $value…');

        final item = await _lookupService.lookupBarcode(value);
        if (!mounted) break;

        if (item != null) {
          setState(() {
            _scannedItems.add(item);
          });
          _updateLookupStatus('Found: ${item.name}', clearAfter: 2);
        } else {
          _updateLookupStatus('Not found: $value', clearAfter: 3);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Product not found for barcode $value'),
                action: SnackBarAction(
                  label: 'Add manually',
                  onPressed: _addItemManually,
                ),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          _updateLookupStatus(null);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Lookup error: $e')));
        }
      } finally {
        _lockedBarcodes.remove(value);
      }

      break; // one barcode at a time
    }
  }

  void _updateLookupStatus(String? status, {int? clearAfter}) {
    _statusClearTimer?.cancel();
    if (!mounted) return;

    setState(() {
      _lastLookupStatus = status;
    });

    if (status != null && clearAfter != null) {
      _statusClearTimer = Timer(Duration(seconds: clearAfter), () {
        if (mounted) {
          setState(() {
            _lastLookupStatus = null;
          });
        }
      });
    }
  }

  // ─────────────────────────────────────────── Item actions ──────
  Future<void> _editItem(int index) async {
    final item = _scannedItems[index];
    final nameCtrl = TextEditingController(text: item.name);
    final qtyCtrl = TextEditingController(text: item.quantity);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.edit_note, color: Colors.green),
            SizedBox(width: 8),
            Text('Change Manually'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('edit_item_name_field'),
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Item Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.shopping_bag_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('edit_item_quantity_field'),
              controller: qtyCtrl,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _scannedItems[index].name = nameCtrl.text.trim();
        _scannedItems[index].quantity = qtyCtrl.text.trim();
      });
    }
    // Controllers are short-lived locals; do NOT call dispose() here —
    // the dialog close animation may still have TextFields subscribed
    // to them, causing a 'controller disposed while still having listeners'
    // red screen. Dart's GC reclaims them safely without explicit disposal.
  }

  void _addItemManually() {
    final idx = _scannedItems.length;
    setState(() {
      _scannedItems.add(ScannedItem(name: '', quantity: '1'));
      if (!_showConfirmation) _showConfirmation = true;
    });
    _editItem(idx);
  }

  void _removeItem(int index) {
    setState(() => _scannedItems.removeAt(index));
  }

  Future<void> _addToPantry() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to save items')),
        );
      }
      return;
    }

    final selected = _scannedItems.where((i) => i.selected).toList();
    if (selected.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No items selected')));
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      final foodsRef = FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('foods');

      for (final item in selected) {
        final newQty = int.tryParse(item.quantity) ?? 1;

        // Check if a food with the same name already exists in pantry
        final existing = await foodsRef
            .where('name', isEqualTo: item.name)
            .limit(1)
            .get();

        if (existing.docs.isNotEmpty) {
          // Parse existing quantity from description and increment
          final doc = existing.docs.first;
          final data = doc.data();
          final desc = data['description'] as String? ?? '';
          final match = RegExp(r'Quantity:\s*(\d+)').firstMatch(desc);
          final oldQty = match != null
              ? (int.tryParse(match.group(1)!) ?? 0)
              : 0;
          final totalQty = oldQty + newQty;
          await doc.reference.update({
            'description': 'Quantity: $totalQty — added via scanner',
          });
        } else {
          // Add as new food
          final food = Food(
            name: item.name,
            description: 'Quantity: $newQty — added via scanner',
            userId: userId,
          );
          await _firestoreService.addFood(userId, food.toMap());
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${selected.length} item${selected.length > 1 ? 's' : ''} '
              'added to pantry',
            ),
          ),
        );
        
        // Reset state instead of popping, since we are in a tab
        setState(() {
          _scannedItems.clear();
          _showConfirmation = false;
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
        setState(() => _isSaving = false);
      }
    }
  }

  // ─────────────────────────────────────────── Build ─────────────
  @override
  Widget build(BuildContext context) {
    if (_isSaving) return _buildSavingView();
    if (_isProcessingOcr) return _buildProcessingView();
    if (_showConfirmation) return _buildConfirmationView();
    return _buildScannerView();
  }

  // ── Scanner view ───────────────────────────────────────────────
  Widget _buildScannerView() {
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // ── Camera feed (mode-dependent) ───────────────────────
            if (_scanMode == _ScanMode.barcode)
              MobileScanner(
                controller: _scannerController!,
                onDetect: _onBarcodeDetected,
              )
            else
              _isCameraReady && _cameraController != null
                  ? SizedBox.expand(
                      child: CameraPreview(_cameraController!),
                    )
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),

            // ── Viewfinder overlay ─────────────────────────────────
            Positioned.fill(
              child: CustomPaint(
                painter: _scanMode == _ScanMode.barcode
                    ? _ViewfinderPainter()
                    : _ReceiptViewfinderPainter(
                        wScale: _receiptViewfinderWScale,
                        hScale: _receiptViewfinderHScale,
                        color: primary,
                      ),
              ),
            ),

            // ── Top bar ────────────────────────────────────────────
            Positioned(
              top: 0, left: 0, right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withAlpha(180), Colors.transparent],
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 8),
                    const Text(
                      'Scan Ingredients',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        _scanMode == _ScanMode.receipt && _isFlashOn
                            ? Icons.flash_on
                            : Icons.flash_off,
                        color: Colors.white,
                      ),
                      onPressed: _toggleFlash,
                    ),
                  ],
                ),
              ),
            ),

            // ── Mode toggle pill ───────────────────────────────────
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(160),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _modeTab(
                        key: const ValueKey('barcode_mode_tab'),
                        icon: Icons.qr_code_scanner,
                        label: 'Barcode',
                        mode: _ScanMode.barcode,
                        primary: primary,
                      ),
                      const SizedBox(width: 4),
                      _modeTab(
                        key: const ValueKey('receipt_mode_tab'),
                        icon: Icons.receipt_long,
                        label: 'Receipt',
                        mode: _ScanMode.receipt,
                        primary: primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Instruction text ───────────────────────────────────
            Positioned(
              top: 110,
              left: 24,
              right: 24,
              child: Text(
                _scanMode == _ScanMode.barcode
                    ? 'Point camera at a barcode'
                    : 'Align receipt in the frame, then tap capture',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withAlpha(220),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  shadows: [
                    Shadow(blurRadius: 8, color: Colors.black.withAlpha(150)),
                  ],
                ),
              ),
            ),

            // ── Barcode lookup status ──────────────────────────────
            if (_scanMode == _ScanMode.barcode && _lastLookupStatus != null)
              Positioned(
                bottom: 160,
                left: 24,
                right: 24,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(180),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_lastLookupStatus!.startsWith('Looking up'))
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(
                              color: primary, strokeWidth: 2,
                            ),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          _lastLookupStatus!,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── Drag-to-resize Gesture Overlay (Receipt mode only) ──
            if (_scanMode == _ScanMode.receipt)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onPanUpdate: (details) {
                    final size = MediaQuery.of(context).size;
                    final center = Offset(size.width / 2, size.height / 2);
                    final touch = details.localPosition;
                    
                    // Independent axis scaling based on distance from center
                    final dx = (touch.dx - center.dx).abs();
                    final dy = (touch.dy - center.dy).abs();
                    
                    // Base half-dimensions at 1.0 scale
                    final baseHalfW = size.width * 0.75 / 2;
                    final baseHalfH = size.height * 0.65 / 2;
                    
                    setState(() {
                      _receiptViewfinderWScale = (dx / baseHalfW).clamp(0.05, 1.3);
                      _receiptViewfinderHScale = (dy / baseHalfH).clamp(0.08, 1.4);
                    });
                  },
                ),
              ),

            // ── Receipt capture & Gallery buttons ──────────────────
            if (_scanMode == _ScanMode.receipt)
              Positioned(
                bottom: 100,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Gallery button
                    IconButton.filledTonal(
                      iconSize: 28,
                      padding: const EdgeInsets.all(16),
                      onPressed: _onPickImage,
                      icon: const Icon(Icons.photo_library_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: primary.withAlpha(40),
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 32),
                    // Capture button
                    GestureDetector(
                      key: const ValueKey('capture_receipt_button'),
                      onTap: _onCapture,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                          color: Colors.white.withAlpha(30),
                        ),
                        child: Center(
                          child: Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 32),
                    // Placeholder for balance
                    const Opacity(
                      opacity: 0,
                      child: IconButton(onPressed: null, icon: Icon(Icons.photo_library)),
                    ),
                  ],
                ),
              ),

            // ── Barcode review button ──────────────────────────────
            if (_scannedItems.isNotEmpty)
              Positioned(
                bottom: _scanMode == _ScanMode.barcode ? 100 : 30,
                left: 32,
                right: 32,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withAlpha(80),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    key: const ValueKey('review_items_button'),
                    onPressed: () => setState(() => _showConfirmation = true),
                    icon: const Icon(Icons.checklist_rounded),
                    label: Text('Review Scanned Items (${_scannedItems.length})'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Pill-shaped tab button used inside the mode toggle.
  Widget _modeTab({
    required Key key,
    required IconData icon,
    required String label,
    required _ScanMode mode,
    required Color primary,
  }) {
    final isSelected = _scanMode == mode;
    return GestureDetector(
      key: key,
      onTap: () async {
        if (_scanMode == mode) return;
        
        final targetMode = mode;

        try {
          if (targetMode == _ScanMode.receipt) {
            // 1. Stop barcode scanner first to release camera
            await _scannerController?.stop();
            _isFlashOn = false;
            // 2. Initialize receipt camera
            await _initCamera();
            if (mounted) setState(() => _scanMode = targetMode);
          } else {
            // 1. Dispose receipt camera first
            if (_cameraController != null) {
              await _cameraController!.dispose();
              _cameraController = null;
            }
            _isCameraReady = false;
            _isFlashOn = false;
            
            // 2. Switch UI mode so MobileScanner is re-added to tree
            if (mounted) setState(() => _scanMode = targetMode);
            
            // 3. Small delay to let OS release camera hardware
            await Future.delayed(const Duration(milliseconds: 150));
            
            // 4. Resume barcode scanner
            await _scannerController?.start();
          }
        } catch (e) {
          debugPrint('Error switching scan modes: $e');
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
  // ── Flash / Torch toggle ───────────────────────────────────────
  Future<void> _toggleFlash() async {
    if (_scanMode == _ScanMode.barcode) {
      await _scannerController?.toggleTorch();
    } else {
      if (_cameraController == null || !_cameraController!.value.isInitialized) return;
      try {
        final newMode = _isFlashOn ? FlashMode.off : FlashMode.torch;
        await _cameraController!.setFlashMode(newMode);
        setState(() => _isFlashOn = !_isFlashOn);
      } catch (e) {
        debugPrint('Error toggling flash: $e');
      }
    }
  }

  // ── Gallery image picker ──────────────────────────────────────
  Future<void> _onPickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2000,
      );
      if (image == null) return;
      await _processImageFile(image.path);
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  // ── OCR capture handler ─────────────────────────────────────────
  Future<void> _onCapture() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      final file = await controller.takePicture();
      
      // Calculate relative crop coordinates from our state
      // (Mirroring the logic in _ReceiptViewfinderPainter)
      final double relW = 0.75 * _receiptViewfinderWScale;
      final double relH = 0.65 * _receiptViewfinderHScale;
      final double relX = (1.0 - relW) / 2;
      final double relY = (1.0 - relH) / 2;

      setState(() => _isProcessingOcr = true);

      // Perform physical crop
      final croppedPath = await _cropImage(file.path, relX, relY, relW, relH);
      
      await _processImageFile(croppedPath, isTemporary: true);
      
      // Clean up the original full-size photo
      try { await File(file.path).delete(); } catch (_) {}
    } catch (e) {
      debugPrint('Error capturing or cropping photo: $e');
      if (mounted) {
        setState(() => _isProcessingOcr = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to capture or crop image')),
        );
      }
    }
  }

  /// Crops the image at [path] using relative coordinates [0..1]
  Future<String> _cropImage(
    String path, 
    double relX, 
    double relY, 
    double relW, 
    double relH
  ) async {
    final bytes = await File(path).readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return path;

    // Handle potential orientation issues from camera EXIF
    final orientedImage = img.bakeOrientation(image);

    final int x = (relX * orientedImage.width).toInt();
    final int y = (relY * orientedImage.height).toInt();
    final int w = (relW * orientedImage.width).toInt();
    final int h = (relH * orientedImage.height).toInt();

    final cropped = img.copyCrop(
      orientedImage, 
      x: x, 
      y: y, 
      width: w, 
      height: h
    );
    
    final croppedPath = path.replaceAll('.jpg', '_cropped.jpg');
    await File(croppedPath).writeAsBytes(img.encodeJpg(cropped));
    return croppedPath;
  }

  /// Shared processing logic for both camera and gallery
  Future<void> _processImageFile(String path, {bool isTemporary = false}) async {
    setState(() => _isProcessingOcr = true);
    try {
      final rawLines = await _ocrService.extractLines(path);
      final items = _parserService.parse(rawLines);
      if (isTemporary) {
        try { await File(path).delete(); } catch (_) {}
      }
      if (!mounted) return;
      if (items.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No items found. Try a clearer photo.')),
        );
        setState(() => _isProcessingOcr = false);
        return;
      }
      setState(() {
        _scannedItems.addAll(items);
        _isProcessingOcr = false;
        _showConfirmation = true;
      });
    } catch (e) {
      debugPrint('OCR error: $e');
      if (mounted) {
        setState(() => _isProcessingOcr = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to process image')),
        );
      }
    }
  }

  // ── Processing overlay (shown while OCR runs) ─────────────────────
  Widget _buildProcessingView() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Reading Receipt…',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Extracting items with OCR',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }

  // ── Confirmation view ─────────────────────────────────────────
  Widget _buildConfirmationView() {
    final selectedCount = _scannedItems.where((i) => i.selected).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Items'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _showConfirmation = false),
        ),
      ),
      body: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withAlpha(25),
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.primary.withAlpha(50),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_outline,
                    color: Theme.of(context).colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_scannedItems.length} '
                        'item${_scannedItems.length != 1 ? 's' : ''} scanned',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Review and edit before adding to pantry',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Item list
          Expanded(
            child: _scannedItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          'No items yet',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _addItemManually,
                          icon: const Icon(Icons.add),
                          label: const Text('Add item manually'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: _scannedItems.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _scannedItems.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextButton.icon(
                            key: const ValueKey('add_item_manually_button'),
                            onPressed: _addItemManually,
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text('Add item manually'),
                          ),
                        );
                      }
                      return _buildItemCard(index);
                    },
                  ),
          ),

          // Bottom action bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(20),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$selectedCount '
                      'item${selectedCount != 1 ? 's' : ''} selected',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    key: const ValueKey('add_to_pantry_button'),
                    onPressed: selectedCount > 0 ? _addToPantry : null,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text('Add to Pantry ($selectedCount)'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(int index) {
    final item = _scannedItems[index];
    final colorScheme = Theme.of(context).colorScheme;
    final primaryColor = colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.selected
              ? primaryColor.withAlpha(50)
              : Colors.white.withAlpha(5),
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => item.selected = !item.selected),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: item.selected
                      ? primaryColor.withAlpha(30)
                      : Colors.grey.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: Checkbox(
                  key: ValueKey('item_checkbox_$index'),
                  value: item.selected,
                  activeColor: primaryColor,
                  checkColor: Colors.white,
                  side: BorderSide.none,
                  shape: const CircleBorder(),
                  onChanged: (v) => setState(() => item.selected = v ?? true),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name.isEmpty ? '(unnamed item)' : item.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: item.selected ? Colors.white : Colors.grey,
                        decoration: item.selected
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          'Qty: ${item.quantity}',
                          style: TextStyle(
                            fontSize: 13,
                            color: item.selected
                                ? Colors.grey[400]
                                : Colors.grey[600],
                          ),
                        ),
                        if (item.category != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: item.source == 'ocr'
                                  ? primaryColor.withAlpha(30)
                                  : Theme.of(context).colorScheme.primary.withAlpha(30),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: item.source == 'ocr'
                                    ? primaryColor.withAlpha(80)
                                    : Theme.of(context).colorScheme.primary.withAlpha(80),
                              ),
                            ),
                            child: Text(
                              item.category!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: item.source == 'ocr'
                                    ? primaryColor
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    key: ValueKey('edit_item_$index'),
                    onPressed: () => _editItem(index),
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: primaryColor,
                    ),
                    tooltip: 'Edit item',
                  ),
                  IconButton(
                    key: ValueKey('delete_item_$index'),
                    icon: Icon(Icons.close, size: 20, color: Colors.red[300]),
                    onPressed: () => _removeItem(index),
                    tooltip: 'Remove',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Saving view ───────────────────────────────────────────────
  Widget _buildSavingView() {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: CircularProgressIndicator(
                color: colorScheme.primary,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Adding to Pantry...',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Updating your ingredients inventory',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Viewfinder overlay painter
// ═════════════════════════════════════════════════════════════════
class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final primaryColor = const Color(0xFF2196F3); // Bright Blue accent

    // Dim the background outside viewfinder
    final overlayPaint = Paint()
      ..color = Colors.black.withAlpha(160)
      ..style = PaintingStyle.fill;

    final double w = size.width * 0.8;
    final double h = w * 0.6;
    final double left = (size.width - w) / 2;
    final double top = (size.height - h) / 2;

    final viewfinderRect = Rect.fromLTWH(left, top, w, h);
    final rrect = RRect.fromRectAndRadius(
      viewfinderRect,
      const Radius.circular(20),
    );

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, overlayPaint);

    // Glowing main border
    final borderPaint = Paint()
      ..color = primaryColor.withAlpha(50)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    // Premium corner brackets
    final bracketPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    const cl = 40.0; // Corner length
    const cr = 20.0; // Corner radius

    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cl)
        ..lineTo(left, top + cr)
        ..quadraticBezierTo(left, top, left + cr, top)
        ..lineTo(left + cl, top),
      bracketPaint,
    );

    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top)
        ..lineTo(left + w - cr, top)
        ..quadraticBezierTo(left + w, top, left + w, top + cr)
        ..lineTo(left + w, top + cl),
      bracketPaint,
    );

    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + h - cl)
        ..lineTo(left, top + h - cr)
        ..quadraticBezierTo(left, top + h, left + cr, top + h)
        ..lineTo(left + cl, top + h),
      bracketPaint,
    );

    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top + h)
        ..lineTo(left + w - cr, top + h)
        ..quadraticBezierTo(left + w, top + h, left + w, top + h - cr)
        ..lineTo(left + w, top + h - cl),
      bracketPaint,
    );

    // Subtle scan line (animated if state provided)
    final scanLinePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          primaryColor.withAlpha(0),
          primaryColor.withAlpha(150),
          primaryColor.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(left, top + h * 0.4, w, 2))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(left, top + h * 0.5),
      Offset(left + w, top + h * 0.5),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═════════════════════════════════════════════════════════════════
//  Receipt viewfinder overlay painter
//  Draws a tall portrait rectangle suited for grocery receipts.
// ═════════════════════════════════════════════════════════════════
class _ReceiptViewfinderPainter extends CustomPainter {
  final double wScale;
  final double hScale;
  final Color color;
  _ReceiptViewfinderPainter({
    this.wScale = 1.0, 
    this.hScale = 1.0,
    this.color = const Color(0xFF007AFF),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final primaryColor = color;

    // Dim area outside the receipt frame
    final overlayPaint = Paint()
      ..color = Colors.black.withAlpha(160)
      ..style = PaintingStyle.fill;

    // Portrait rectangle — base: 75 % width, 65 % height, adjusted by axis scales
    final double w = size.width * 0.75 * wScale;
    final double h = size.height * 0.65 * hScale;
    final double left = (size.width - w) / 2;
    final double top = (size.height - h) / 2;

    final viewfinderRect = Rect.fromLTWH(left, top, w, h);
    final rrect = RRect.fromRectAndRadius(
      viewfinderRect,
      const Radius.circular(16),
    );

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, overlayPaint);

    // Glowing border
    final borderPaint = Paint()
      ..color = primaryColor.withAlpha(60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    // Corner brackets
    final bracketPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    const cl = 32.0;
    const cr = 16.0;

    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + cl)
        ..lineTo(left, top + cr)
        ..quadraticBezierTo(left, top, left + cr, top)
        ..lineTo(left + cl, top),
      bracketPaint,
    );
    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top)
        ..lineTo(left + w - cr, top)
        ..quadraticBezierTo(left + w, top, left + w, top + cr)
        ..lineTo(left + w, top + cl),
      bracketPaint,
    );
    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + h - cl)
        ..lineTo(left, top + h - cr)
        ..quadraticBezierTo(left, top + h, left + cr, top + h)
        ..lineTo(left + cl, top + h),
      bracketPaint,
    );
    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(left + w - cl, top + h)
        ..lineTo(left + w - cr, top + h)
        ..quadraticBezierTo(left + w, top + h, left + w, top + h - cr)
        ..lineTo(left + w, top + h - cl),
      bracketPaint,
    );

    // Horizontal scan line
    final scanLinePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          primaryColor.withAlpha(0),
          primaryColor.withAlpha(140),
          primaryColor.withAlpha(0),
        ],
      ).createShader(Rect.fromLTWH(left, top + h * 0.4, w, 2))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawLine(
      Offset(left, top + h * 0.5),
      Offset(left + w, top + h * 0.5),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReceiptViewfinderPainter oldDelegate) =>
      oldDelegate.wScale != wScale || oldDelegate.hScale != hScale;
}
