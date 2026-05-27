import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/scanned_item.dart';
import '../models/food.dart';
import '../services/receipt_scan_service.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/ocr_service.dart';
import '../services/receipt_parser_service.dart';
import '../services/naive_bayes_classifier.dart';
import '../services/tflite_classifier_service.dart';
import '../services/image_processor.dart';
import '../widgets/scan_overlays.dart';
import '../widgets/confirmation_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/app_localizations.dart';

/// Scanning mode selected by the user.
enum _ScanMode { barcode, receipt }

/// Dual-mode food scanning screen.
class ScanReceiptScreen extends StatefulWidget {
  const ScanReceiptScreen({
    super.key,
    this.lookupService,
    this.firestoreService,
    this.authService,
    this.controller,
    this.parserService,
  });

  final BarcodeLookupService? lookupService;
  final FirestoreService? firestoreService;
  final AuthService? authService;
  final MobileScannerController? controller;
  final ReceiptParserService? parserService;

  @override
  State<ScanReceiptScreen> createState() => _ScanReceiptScreenState();
}

class _ScanReceiptScreenState extends State<ScanReceiptScreen> {
  // ── Services ───────────────────────────────────────────────────
  late final BarcodeLookupService _lookupService;
  final OcrService _ocrService = OcrService();
  late final ReceiptParserService _parserService;
  final ImageProcessor _imageProcessor = ImageProcessor();

  // ── Scan mode ──────────────────────────────────────────────────
  _ScanMode _scanMode = _ScanMode.barcode;
  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  // ── Barcode scanner ────────────────────────────────────────────
  MobileScannerController? _scannerController;

  // ── Receipt / OCR camera ───────────────────────────────────────
  CameraController? _cameraController;
  bool _isCameraReady = false;
  bool _isProcessingOcr = false;
  bool _isFlashOn = false;
  double _receiptViewfinderWScale = 1.0;
  double _receiptViewfinderHScale = 1.0;
  final ImagePicker _picker = ImagePicker();

  // ── ML classifier ───────────────────────────────────────────────
  NaiveBayesClassifier? _classifier;
  TfliteClassifierService? _tfliteService;

  // ── State ──────────────────────────────────────────────────────
  final List<ScannedItem> _scannedItems = <ScannedItem>[];
  final Set<String> _lockedBarcodes = <String>{};
  bool _showConfirmation = false;
  bool _isSaving = false;
  String? _lastLookupStatus;
  Timer? _statusClearTimer;

  @override
  void initState() {
    super.initState();
    _lookupService = widget.lookupService ?? OpenFoodFactsService();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    // Initialise classifier first, then share it with the parser
    _initClassifier();
  }

  /// Loads or seeds the Naive Bayes classifier, then wires it into the
  /// parser service so the classifier and parser share the same instance.
  Future<void> _initClassifier() async {
    if (widget.parserService?.classifier != null) {
      _classifier = widget.parserService!.classifier;
      _parserService = widget.parserService!;
      debugPrint(
        '[ScanScreen] Using injected parser service (classifier: ${_classifier!.hasSufficientData})',
      );
      return;
    }

    final TfliteClassifierService tflite = TfliteClassifierService();
    await tflite.load();
    _tfliteService = tflite;
    debugPrint('[ScanScreen] TFLite loaded: ${tflite.isAvailable}');

    // Always start from a fresh seeded classifier — never load full
    // saved state, which may be corrupted.
    _classifier = _createSeededClassifier();
    debugPrint(
      '[ScanScreen] Seeded classifier with ${_classifier!.totalExamples} examples',
    );

    // Replay any user corrections stored as deltas over the seed.
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString('food_classifier_corrections');
      if (saved != null && saved.isNotEmpty) {
        final List<dynamic> raw = jsonDecode(saved) as List<dynamic>;
        final List<Map<String, dynamic>> corrections = raw
            .cast<Map<String, dynamic>>();
        _classifier!.applyCorrections(corrections);
        debugPrint(
          '[ScanScreen] Applied ${corrections.length} correction deltas',
        );
      }
    } catch (e) {
      debugPrint('[ScanScreen] Failed to load classifier corrections: $e');
    }

    _parserService = ReceiptParserService(
      classifier: _classifier,
      tflite: _tfliteService,
    );
  }

  /// Persists user correction deltas (not full state) to SharedPreferences.
  Future<void> _saveClassifier() async {
    if (_classifier == null) return;
    try {
      final NaiveBayesClassifier seed = _createSeededClassifier();
      final List<Map<String, dynamic>> corrections = _classifier!
          .collectCorrections(seed);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'food_classifier_corrections',
        jsonEncode(corrections),
      );
      debugPrint('[ScanScreen] Saved ${corrections.length} correction deltas');
    } catch (e) {
      debugPrint('[ScanScreen] Failed to save classifier corrections: $e');
    }
  }

  /// Creates a classifier seeded from the full parser keyword lists.
  /// Uses [ReceiptParserService.withClassifier] internally so the seeds
  /// stay in sync as [ReceiptParserService._categoryKeywords] grows.
  NaiveBayesClassifier _createSeededClassifier() {
    return ReceiptParserService.withClassifier().classifier!;
  }

  Future<void> _initCamera() async {
    if (_isCameraReady) return;
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty || !mounted) return;
      final CameraController controller = CameraController(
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
    _tfliteService?.close();
    super.dispose();
  }

  // ─────────────────────────────────────────── Barcode handling ──
  void _onBarcodeDetected(BarcodeCapture capture) async {
    if (_showConfirmation || _scanMode != _ScanMode.barcode) return;

    for (final Barcode barcode in capture.barcodes) {
      final String? value = barcode.rawValue;
      if (value == null || value.isEmpty) continue;
      if (_lockedBarcodes.contains(value)) continue;
      _lockedBarcodes.add(value);

      try {
        if (_scannedItems.any((ScannedItem i) => i.barcode == value)) break;

        _updateLookupStatus(
          context.tr('lookingUp').replaceFirst('{value}', value),
        );
        final ScannedItem? item = await _lookupService.lookupBarcode(value);
        if (!mounted) break;

        if (item != null) {
          setState(() => _scannedItems.add(item));
          _updateLookupStatus(
            context.tr('found').replaceFirst('{value}', item.name),
            clearAfter: 2,
          );
        } else {
          _updateLookupStatus(
            context.tr('notFound').replaceFirst('{value}', value),
            clearAfter: 3,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.tr('productNotFound').replaceFirst('{value}', value),
                ),
                action: SnackBarAction(
                  label: context.tr('addManually'),
                  onPressed: _addItemManually,
                ),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          _updateLookupStatus(null);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                context.tr('lookupError').replaceFirst('{error}', e.toString()),
              ),
            ),
          );
        }
      } finally {
        _lockedBarcodes.remove(value);
      }
      break;
    }
  }

  void _updateLookupStatus(String? status, {int? clearAfter}) {
    _statusClearTimer?.cancel();
    if (!mounted) return;
    setState(() => _lastLookupStatus = status);
    if (status != null && clearAfter != null) {
      _statusClearTimer = Timer(Duration(seconds: clearAfter), () {
        if (mounted) setState(() => _lastLookupStatus = null);
      });
    }
  }

  // ─────────────────────────────────────────── Item actions ──────
  Future<void> _editItem(int index) async {
    final ScannedItem item = _scannedItems[index];
    final TextEditingController nameCtrl = TextEditingController(
      text: item.name,
    );
    final TextEditingController qtyCtrl = TextEditingController(
      text: item.quantity,
    );

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: <Widget>[
            const Icon(Icons.edit_note, color: Colors.green),
            const SizedBox(width: 8),
            Text(context.tr('changeManually')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const ValueKey<String>('edit_item_name_field'),
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: context.tr('itemName'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey<String>('edit_item_quantity_field'),
              controller: qtyCtrl,
              decoration: InputDecoration(
                labelText: context.tr('quantity'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.numbers),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('save')),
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
  }

  void _addItemManually() {
    final int idx = _scannedItems.length;
    setState(() {
      _scannedItems.add(ScannedItem(name: '', quantity: '1'));
      if (!_showConfirmation) _showConfirmation = true;
    });
    _editItem(idx);
  }

  void _removeItem(int index) {
    final ScannedItem removed = _scannedItems[index];
    // Train the classifier: user confirmed this is NOT food
    if (_classifier != null) {
      _classifier!.train(removed.name, false);
      _saveClassifier();
    }
    setState(() => _scannedItems.removeAt(index));
  }

  Future<void> _addToPantry() async {
    final String? userId = _authService.currentUser?.uid;
    if (userId == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('pleaseSignInToSave'))),
        );
      }
      return;
    }

    final List<ScannedItem> selected = _scannedItems
        .where((ScannedItem i) => i.selected)
        .toList();
    if (selected.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('noItemsSelected'))));
      }
      return;
    }

    setState(() => _isSaving = true);

    try {
      final String description = context.tr('addedViaScanner');
      for (final ScannedItem item in selected) {
        final double qty = double.tryParse(item.quantity) ?? 1.0;
        final Food food = Food(
          name: item.name,
          description: description,
          userId: userId,
          quantity: qty,
          unit: 'items',
        );
        await _firestoreService.addFood(userId, food.toMap());
      }
      if (mounted) {
        final String msg =
            (selected.length == 1
                    ? context.tr('itemAddedToPantry')
                    : context.tr('itemsAddedToPantry'))
                .replaceFirst('{count}', '${selected.length}');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
        setState(() {
          _scannedItems.clear();
          _showConfirmation = false;
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr('errorSaving').replaceFirst('{error}', e.toString()),
            ),
          ),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isSaving) return _buildSavingView();
    if (_isProcessingOcr) return _buildProcessingView();
    if (_showConfirmation) {
      return ConfirmationView(
        scannedItems: _scannedItems,
        onBack: () => setState(() => _showConfirmation = false),
        onAddItemManually: _addItemManually,
        onEditItem: _editItem,
        onRemoveItem: _removeItem,
        onToggleSelect: (int idx, bool val) =>
            setState(() => _scannedItems[idx].selected = val),
        onAddToPantry: _addToPantry,
      );
    }
    return _buildScannerView();
  }

  Widget _buildScannerView() {
    final Color primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            if (_scanMode == _ScanMode.barcode)
              MobileScanner(
                controller: _scannerController!,
                onDetect: _onBarcodeDetected,
              )
            else
              _isCameraReady && _cameraController != null
                  ? SizedBox.expand(child: CameraPreview(_cameraController!))
                  : const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),

            Positioned.fill(
              child: CustomPaint(
                painter: _scanMode == _ScanMode.barcode
                    ? const ViewfinderPainter()
                    : ReceiptViewfinderPainter(
                        wScale: _receiptViewfinderWScale,
                        hScale: _receiptViewfinderHScale,
                        color: primary,
                      ),
              ),
            ),

            _buildTopBar(),
            _buildModeToggle(primary),
            _buildInstructions(),
            if (_scanMode == _ScanMode.barcode && _lastLookupStatus != null)
              _buildLookupStatus(primary),
            if (_scanMode == _ScanMode.receipt) _buildResizeOverlay(),
            if (_scanMode == _ScanMode.receipt) _buildCaptureControls(primary),
            if (_scannedItems.isNotEmpty) _buildReviewButton(primary),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Colors.black.withAlpha(180), Colors.transparent],
          ),
        ),
        child: Row(
          children: <Widget>[
            const SizedBox(width: 8),
            Text(
              context.tr('scanFood'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            IconButton(
              icon: Icon(
                _isFlashOn ? Icons.flash_on : Icons.flash_off,
                color: Colors.white,
              ),
              onPressed: _toggleFlash,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeToggle(Color primary) {
    return Positioned(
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
            children: <Widget>[
              _modeTab(
                key: const ValueKey<String>('barcode_mode_tab'),
                icon: Icons.qr_code_scanner,
                label: context.tr('barcode'),
                mode: _ScanMode.barcode,
                primary: primary,
              ),
              const SizedBox(width: 4),
              _modeTab(
                key: const ValueKey<String>('receipt_mode_tab'),
                icon: Icons.receipt_long,
                label: context.tr('receipt'),
                mode: _ScanMode.receipt,
                primary: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Positioned(
      top: 110,
      left: 24,
      right: 24,
      child: Text(
        _scanMode == _ScanMode.barcode
            ? context.tr('pointCameraAtBarcode')
            : context.tr('alignReceipt'),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withAlpha(220),
          fontSize: 15,
          fontWeight: FontWeight.w500,
          shadows: <Shadow>[
            Shadow(blurRadius: 8, color: Colors.black.withAlpha(150)),
          ],
        ),
      ),
    );
  }

  Widget _buildLookupStatus(Color primary) {
    return Positioned(
      bottom: 160,
      left: 24,
      right: 24,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(180),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (_lastLookupStatus!.startsWith('Looking up'))
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: primary,
                    strokeWidth: 2,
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
    );
  }

  Widget _buildResizeOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanUpdate: (DragUpdateDetails details) {
          final Size size = MediaQuery.of(context).size;
          final Offset center = Offset(size.width / 2, size.height / 2);
          final Offset touch = details.localPosition;
          final double dx = (touch.dx - center.dx).abs();
          final double dy = (touch.dy - center.dy).abs();
          final double baseHalfW = size.width * 0.75 / 2;
          final double baseHalfH = size.height * 0.65 / 2;
          setState(() {
            _receiptViewfinderWScale = (dx / baseHalfW).clamp(0.05, 1.3);
            _receiptViewfinderHScale = (dy / baseHalfH).clamp(0.08, 1.4);
          });
        },
      ),
    );
  }

  Widget _buildCaptureControls(Color primary) {
    return Positioned(
      bottom: 100,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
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
          GestureDetector(
            key: const ValueKey<String>('capture_receipt_button'),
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
          const Opacity(
            opacity: 0,
            child: IconButton(onPressed: null, icon: Icon(Icons.photo_library)),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewButton(Color primary) {
    return Positioned(
      bottom: _scanMode == _ScanMode.barcode ? 100 : 30,
      left: 32,
      right: 32,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: primary.withAlpha(80),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FilledButton.icon(
          key: const ValueKey<String>('review_items_button'),
          onPressed: () => setState(() => _showConfirmation = true),
          icon: const Icon(Icons.checklist_rounded),
          label: Text(
            '${context.tr('reviewScannedItems')} (${_scannedItems.length})',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
    );
  }

  Widget _modeTab({
    required Key key,
    required IconData icon,
    required String label,
    required _ScanMode mode,
    required Color primary,
  }) {
    final bool isSelected = _scanMode == mode;
    return GestureDetector(
      key: key,
      onTap: () async {
        if (_scanMode == mode) return;
        try {
          if (mode == _ScanMode.receipt) {
            await _scannerController?.stop();
            _isFlashOn = false;
            await _initCamera();
            if (mounted) setState(() => _scanMode = mode);
          } else {
            if (_cameraController != null) {
              await _cameraController!.dispose();
              _cameraController = null;
            }
            _isCameraReady = false;
            _isFlashOn = false;
            if (mounted) setState(() => _scanMode = mode);
            await Future<void>.delayed(const Duration(milliseconds: 150));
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
          children: <Widget>[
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

  Future<void> _toggleFlash() async {
    if (_scanMode == _ScanMode.barcode) {
      await _scannerController?.toggleTorch();
      if (mounted) setState(() => _isFlashOn = !_isFlashOn);
    } else {
      if (_cameraController == null ||
          !_cameraController!.value.isInitialized) {
        return;
      }
      try {
        final FlashMode newMode = _isFlashOn ? FlashMode.off : FlashMode.torch;
        await _cameraController!.setFlashMode(newMode);
        setState(() => _isFlashOn = !_isFlashOn);
      } catch (e) {
        debugPrint('Error toggling flash: $e');
      }
    }
  }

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

  Future<void> _onCapture() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    try {
      final XFile file = await _cameraController!.takePicture();
      final double relW = 0.75 * _receiptViewfinderWScale;
      final double relH = 0.65 * _receiptViewfinderHScale;
      final double relX = (1.0 - relW) / 2;
      final double relY = (1.0 - relH) / 2;

      setState(() => _isProcessingOcr = true);
      final String croppedPath = await _imageProcessor.cropImage(
        file.path,
        relX,
        relY,
        relW,
        relH,
      );
      await _processImageFile(croppedPath, isTemporary: true);
      try {
        if (!kIsWeb) {
          await File(file.path).delete();
        }
      } catch (_) {}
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

  Future<void> _processImageFile(
    String path, {
    bool isTemporary = false,
  }) async {
    setState(() => _isProcessingOcr = true);
    try {
      final List<String> rawLines = await _ocrService.extractLines(path);
      debugPrint('[ScanScreen] OCR rawLines (${rawLines.length}): $rawLines');
      final List<ScannedItem> items = _parserService.parse(rawLines);
      debugPrint('[ScanScreen] Parser returned ${items.length} items');
      if (isTemporary) {
        try {
          if (!kIsWeb) {
            await File(path).delete();
          }
        } catch (_) {}
      }
      if (!mounted) return;
      if (items.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('noItemsFound'))));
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
          SnackBar(content: Text(context.tr('failedToProcessImage'))),
        );
      }
    }
  }

  Widget _buildProcessingView() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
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
            Text(
              context.tr('readingReceipt'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('extractingOcr'),
              style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSavingView() {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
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
            Text(
              context.tr('addingToPantry'),
              style: const TextStyle(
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
