import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../model/asset_model.dart';
import '../viewModel/asset_view_model.dart';
import 'asset_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AssetViewModel>().loadAssets();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleSync(AssetViewModel vm) async {
    final message = await vm.syncPendingAudits();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AssetViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Asset Audit'),
        actions: [
          IconButton(
            tooltip: 'Refresh from Server',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : () => vm.loadAssets(forceRefresh: true),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ElevatedButton.icon(
              onPressed: vm.isSyncing ? null : () => _handleSync(vm),
              icon: vm.isSyncing
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.sync, size: 18),
              label: Text(vm.isSyncing ? 'Syncing...' : 'Sync Now'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 1. Dashboard Summary Cards
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                _buildStatCard('Total', vm.totalAssets, Colors.blue),
                const SizedBox(width: 8),
                _buildStatCard('Audited', vm.auditedAssets, Colors.green),
                const SizedBox(width: 8),
                _buildStatCard('Pending', vm.pendingAudits, Colors.orange),
                const SizedBox(width: 8),
                _buildStatCard('Unsynced', vm.pendingSyncCount, Colors.red),
              ],
            ),
          ),

          // 2. Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by Name, Code, or RFID...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    vm.setSearchQuery('');
                  },
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) => vm.setSearchQuery(value),
            ),
          ),

          // 3. Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: ['All', 'Audited', 'Pending'].map((status) {
                final isSelected = vm.filterStatus == status;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(status),
                    selected: isSelected,
                    onSelected: (_) => vm.setFilterStatus(status),
                  ),
                );
              }).toList(),
            ),
          ),

          // 4. Asset List (Loading / Error / Empty / Data)
          Expanded(
            child: _buildBody(vm),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(AssetViewModel vm) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (vm.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
              const SizedBox(height: 12),
              Text(vm.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => vm.loadAssets(forceRefresh: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final assets = vm.filteredAssets;
    if (assets.isEmpty) {
      return const Center(
        child: Text('No assets found.'),
      );
    }

    return RefreshIndicator(
      onRefresh: () => vm.loadAssets(forceRefresh: true),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        itemCount: assets.length,
        itemBuilder: (context, index) {
          final asset = assets[index];
          return _buildAssetCard(asset);
        },
      ),
    );
  }

  Widget _buildAssetCard(AssetModel asset) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${asset.assetCode} - ${asset.assetName}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            _buildAuditBadge(asset.isAudited),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Category: ${asset.category}  |  Location: ${asset.location}'),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('RFID: ${asset.rfidTag}', style: const TextStyle(fontSize: 12)),
                  if (asset.isAudited) _buildSyncBadge(asset.syncStatus),
                ],
              ),
            ],
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AssetDetailScreen(asset: asset),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAuditBadge(bool isAudited) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isAudited ? Colors.green.shade100 : Colors.orange.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        isAudited ? 'Audited' : 'Pending',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: isAudited ? Colors.green.shade800 : Colors.orange.shade800,
        ),
      ),
    );
  }

  Widget _buildSyncBadge(String syncStatus) {
    Color color;
    String text;
    switch (syncStatus) {
      case 'synced':
        color = Colors.green;
        text = 'Synced';
        break;
      case 'failed':
        color = Colors.red;
        text = 'Sync Failed';
        break;
      default:
        color = Colors.amber.shade800;
        text = 'Pending Sync';
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
        ),
      ],
    );
  }
}
