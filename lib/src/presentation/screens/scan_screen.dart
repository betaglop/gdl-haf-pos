import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';

/// Écran de scan de codes-barres avec la caméra.
///
/// Scanne un code-barres, cherche le produit correspondant et l'ajoute au panier.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.dayId});

  final int dayId;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  late final MobileScannerController controller;
  bool _isProcessing = false;
  String? _lastBarcode;

  _ScanScreenState()
      : controller = MobileScannerController(
          formats: [
            BarcodeFormat.ean13,
            BarcodeFormat.ean8,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
            BarcodeFormat.code128,
            BarcodeFormat.code39,
            BarcodeFormat.qrCode,
            BarcodeFormat.dataMatrix,
            BarcodeFormat.pdf417,
            BarcodeFormat.aztec,
            BarcodeFormat.codabar,
          ],
        );

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _handleBarcode(BarcodeCapture capture) {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final String value = barcode.rawValue ?? '';

    if (value.isEmpty || value == _lastBarcode) return;

    setState(() {
      _isProcessing = true;
      _lastBarcode = value;
    });

    _scanAndAddProduct(value);
  }

  Future<void> _scanAndAddProduct(String barcode) async {
    try {
      final product =
          await ref.read(productRepositoryProvider).getProductByBarcode(barcode);

      if (!mounted) return;

      if (product != null) {
        ref.read(cartProvider.notifier).addProduct(product);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} ajouté au panier'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        _showAddManuallyDialog(barcode);
      }
    } catch (e, st) {
      log('Erreur scan: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la lecture du code-barres'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        _resumeCamera();
      }
    }
  }

  void _resumeCamera() {
    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted || _isProcessing) return;

      setState(() {
        _lastBarcode = null;
      });
    });
  }


  void _showAddManuallyDialog(String barcode) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Produit introuvable'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Code-barres : $barcode',
              style: const TextStyle(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom du produit',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: priceCtrl,
              decoration: const InputDecoration(
                labelText: 'Prix (en €)',
                prefixText: '€ ',
                border: OutlineInputBorder(),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final priceStr = priceCtrl.text.trim().replaceAll(',', '.');
              final price = double.tryParse(priceStr);

              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Le nom est obligatoire')),
                );
                return;
              }
              if (price == null || price <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Veuillez entrer un prix valide')),
                );
                return;
              }

              final priceCents = (price * 100).round();

              ref.read(cartProvider.notifier).addManualProduct(
                    reference: 'MANUAL_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    barcode: barcode,
                    unitPriceCents: priceCents,
                  );

              if (context.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name ajouté au panier'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }

              _resumeCamera();
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            controller.stop();
            context.pop();
          },
          tooltip: 'Fermer',
        ),
      ),
      body: MobileScanner(
        controller: controller,
        onDetect: _handleBarcode,
        errorBuilder: (context, error, child) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videocam_off, size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text(
                  'Erreur caméra',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => controller.start(),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        },
        overlayBuilder: (context, constraints) {
          return Stack(
            children: [
              _buildScanOverlay(),
              if (_isProcessing)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 16),
                        Text(
                          'Recherche...',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScanOverlay() {
    return CustomPaint(
      painter: _ScannerOverlayPainter(),
    );
  }
}

/// Dessine l'overlay de scan avec un cadre central transparent.
class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.5)
      ..style = PaintingStyle.fill;

    final scanArea = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.6,
      height: size.width * 0.6,
    );

    // Haut
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, scanArea.top),
      paint,
    );
    // Bas
    canvas.drawRect(
      Rect.fromLTWH(0, scanArea.bottom, size.width, size.height - scanArea.bottom),
      paint,
    );
    // Gauche
    canvas.drawRect(
      Rect.fromLTWH(0, scanArea.top, scanArea.left, scanArea.height),
      paint,
    );
    // Droite
    canvas.drawRect(
      Rect.fromLTWH(scanArea.right, scanArea.top, size.width - scanArea.right, scanArea.height),
      paint,
    );

    // Bordure du cadre
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawRect(scanArea, borderPaint);

    // Coins verts
    final cornerPaint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    const cornerLength = 30.0;

    // Haut-gauche
    canvas.drawLine(
      Offset(scanArea.left, scanArea.top + cornerLength),
      Offset(scanArea.left, scanArea.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanArea.left, scanArea.top),
      Offset(scanArea.left + cornerLength, scanArea.top),
      cornerPaint,
    );

    // Haut-droite
    canvas.drawLine(
      Offset(scanArea.right - cornerLength, scanArea.top),
      Offset(scanArea.right, scanArea.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanArea.right, scanArea.top),
      Offset(scanArea.right, scanArea.top + cornerLength),
      cornerPaint,
    );

    // Bas-gauche
    canvas.drawLine(
      Offset(scanArea.left, scanArea.bottom - cornerLength),
      Offset(scanArea.left, scanArea.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanArea.left, scanArea.bottom),
      Offset(scanArea.left + cornerLength, scanArea.bottom),
      cornerPaint,
    );

    // Bas-droite
    canvas.drawLine(
      Offset(scanArea.right - cornerLength, scanArea.bottom),
      Offset(scanArea.right, scanArea.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(scanArea.right, scanArea.bottom - cornerLength),
      Offset(scanArea.right, scanArea.bottom),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
