import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../model/asset_model.dart';
import '../viewModel/asset_view_model.dart';


class AssetDetailScreen extends StatefulWidget {
  final AssetModel asset;

  const AssetDetailScreen({super.key, required this.asset});

  @override
  State<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends State<AssetDetailScreen> {
  String _selectedCondition = 'Good';
  final TextEditingController _remarksController = TextEditingController();
  final List<String> _conditions = ['Good', 'Damaged', 'Not Working'];

  @override
  void initState() {
    super.initState();
    if (widget.asset.isAudited) {
      _selectedCondition = widget.asset.condition ?? 'Good';
      _remarksController.text = widget.asset.remarks ?? '';
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return '-';
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  Future<void> _submitAudit() async {
    final vm = context.read<AssetViewModel>();
    final saved = await vm.markAssetAsAudited(
      asset: widget.asset,
      condition: _selectedCondition,
      remarks: _remarksController.text,
    );

    if (!mounted) return;
    if (saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Audit saved locally! Tap Sync Now when online.')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This asset has already been audited.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final asset = widget.asset;
    final isLocked = asset.isAudited;

    return Scaffold(
      appBar: AppBar(title: Text(asset.assetCode)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Asset Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asset.assetName,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 20),
                    _infoRow('Asset Code', asset.assetCode),
                    _infoRow('Category', asset.category),
                    _infoRow('Location', asset.location),
                    _infoRow('RFID Tag', asset.rfidTag),
                    _infoRow('Audit Status', asset.isAudited ? 'Audited' : 'Pending'),
                    if (asset.isAudited) ...[
                      _infoRow('Audited At', _formatDate(asset.auditedAt)),
                      _infoRow('Sync Status', asset.syncStatus.toUpperCase()),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Audit Form Section
            const Text(
              'Asset Condition',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _conditions.map((cond) {
                return ChoiceChip(
                  label: Text(cond),
                  selected: _selectedCondition == cond,
                  onSelected: isLocked
                      ? null
                      : (selected) {
                    if (selected) {
                      setState(() => _selectedCondition = cond);
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            const Text(
              'Remarks',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _remarksController,
              enabled: !isLocked,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Enter audit remarks (optional)...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: isLocked ? null : _submitAudit,
                icon: Icon(isLocked ? Icons.check_circle : Icons.verified),
                label: Text(isLocked ? 'Already Audited' : 'Mark as Audited'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
