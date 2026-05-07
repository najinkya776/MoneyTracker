import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/receipt_service.dart';

class ReceiptScannerScreen extends StatefulWidget {
  const ReceiptScannerScreen({super.key});

  @override
  State<ReceiptScannerScreen> createState() => _ReceiptScannerScreenState();
}

class _ReceiptScannerScreenState extends State<ReceiptScannerScreen> {
  final _service = ReceiptService();
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  XFile? _imageFile;
  ReceiptData? _parsed;
  bool _scanning = false;
  String? _error;

  @override
  void dispose() {
    _service.dispose();
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final file = source == ImageSource.camera
        ? await _service.pickFromCamera()
        : await _service.pickFromGallery();
    if (file == null || !mounted) return;

    setState(() {
      _imageFile = file;
      _scanning = true;
      _error = null;
      _parsed = null;
    });

    try {
      final data = await _service.scanFile(file);
      if (!mounted) return;
      if (data == null) {
        setState(() {
          _scanning = false;
          _error = 'Could not find a total amount. Please enter it manually.';
        });
        return;
      }
      setState(() {
        _scanning = false;
        _parsed = data;
        _amountCtrl.text = data.amount.toStringAsFixed(2);
        _merchantCtrl.text = data.merchant ?? '';
        _descCtrl.text = data.description;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanning = false;
          _error = 'Scan failed: ${e.toString()}';
        });
      }
    }
  }

  void _useData() {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount')),
      );
      return;
    }
    Navigator.pop(
      context,
      ReceiptData(
        amount: amount,
        merchant: _merchantCtrl.text.trim().isEmpty ? null : _merchantCtrl.text.trim(),
        description: _descCtrl.text.trim().isEmpty ? 'Receipt' : _descCtrl.text.trim(),
        date: _parsed?.date ?? DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Receipt'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _imageFile == null ? _buildPicker() : _buildPreview(),
    );
  }

  Widget _buildPicker() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.receipt_long_outlined, size: 72, color: AppColors.textHint),
          const SizedBox(height: 24),
          const Text(
            'Scan a receipt to auto-fill transaction details',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 40),
          FilledButton.icon(
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Take Photo'),
            onPressed: () => _pick(ImageSource.camera),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choose from Gallery'),
            onPressed: () => _pick(ImageSource.gallery),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image preview
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(_imageFile!.path),
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 16),

          // Scan status
          if (_scanning) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 12),
            const Text('Extracting text…',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary)),
          ],

          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.expense.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_error!, style: const TextStyle(color: AppColors.expense)),
            ),
            const SizedBox(height: 16),
          ],

          if (!_scanning) ...[
            if (_parsed != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.income.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: AppColors.income, size: 18),
                    const SizedBox(width: 8),
                    const Text('Data extracted — review before adding',
                        style: TextStyle(color: AppColors.income, fontSize: 13)),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // Editable fields
            TextFormField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Amount *',
                prefixText: '₹  ',
                border: OutlineInputBorder(),
              ),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _merchantCtrl,
              decoration: const InputDecoration(
                labelText: 'Merchant',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: const Text('Use This Data'),
              onPressed: _useData,
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Scan Again'),
              onPressed: () => setState(() {
                _imageFile = null;
                _parsed = null;
                _error = null;
                _amountCtrl.clear();
                _merchantCtrl.clear();
                _descCtrl.clear();
              }),
            ),
          ],
        ],
      ),
    );
  }
}
