import 'package:flutter/material.dart';

import '../model/asset_model.dart';
import '../services/api_services.dart';
import '../services/db_helper.dart';

class AssetViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  List<AssetModel> _allAssets = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;

  String _searchQuery = '';
  String _filterStatus = 'All'; // 'All', 'Audited', 'Pending'

  // Getters
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;
  String get filterStatus => _filterStatus;

  // Dashboard Counts
  int get totalAssets => _allAssets.length;
  int get auditedAssets => _allAssets.where((a) => a.isAudited).length;
  int get pendingAudits => _allAssets.where((a) => !a.isAudited).length;
  int get pendingSyncCount => _allAssets
      .where((a) => a.syncStatus == 'pending' || a.syncStatus == 'failed')
      .length;

  // Filtered + Searched List
  List<AssetModel> get filteredAssets {
    return _allAssets.where((asset) {
      // 1. Filter by Audit Status
      if (_filterStatus == 'Audited' && !asset.isAudited) return false;
      if (_filterStatus == 'Pending' && asset.isAudited) return false;

      // 2. Search by Name, Code, or RFID Tag
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = asset.assetName.toLowerCase().contains(q);
        final matchesCode = asset.assetCode.toLowerCase().contains(q);
        final matchesRfid = asset.rfidTag.toLowerCase().contains(q);
        return matchesName || matchesCode || matchesRfid;
      }
      return true;
    }).toList();
  }

  // Offline-first load: SQLite turant dikhao, phir background mein assets + audits merge karo
  Future<void> loadAssets({bool forceRefresh = false}) async {
    _errorMessage = null;

    try {
      _allAssets = await _dbHelper.getAllAssets();
    } catch (e) {
      _errorMessage = 'Database error: $e';
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (_allAssets.isEmpty || forceRefresh) {
      _isLoading = true;
    } else {
      _isLoading = false;
    }
    notifyListeners();

    try {
      final apiAssets = await _apiService.fetchAssetsWithAudits();
      await _dbHelper.upsertAssetsFromApi(apiAssets);
      _allAssets = await _dbHelper.getAllAssets();
      _errorMessage = null;
    } catch (_) {
      if (_allAssets.isEmpty) {
        _errorMessage =
        'Offline mode: No local assets found. Connect to internet to download.';
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterStatus(String status) {
    _filterStatus = status;
    notifyListeners();
  }

  // Offline Audit Save (Duplicate prevention built-in)
  Future<bool> markAssetAsAudited({
    required AssetModel asset,
    required String condition,
    required String remarks,
  }) async {
    // Prevent duplicate audit
    if (asset.isAudited) return false;

    asset.isAudited = true;
    asset.condition = condition;
    asset.remarks = remarks.trim();
    asset.auditedAt = DateTime.now().toIso8601String();
    asset.syncStatus = 'pending';

    await _dbHelper.saveAudit(asset);
    _allAssets = await _dbHelper.getAllAssets();
    notifyListeners();
    return true;
  }

  // Sync Now Logic (Cross-device duplicate prevention included)
  Future<String> syncPendingAudits() async {
    final pendingList = await _dbHelper.getPendingSyncAssets();
    if (pendingList.isEmpty) {
      return 'All records are already synced.';
    }

    _isSyncing = true;
    notifyListeners();

    // POST karne se pehle server audits check karo (duplicate POST prevent karne ke liye)
    Map< String, Map< String, dynamic > >? serverAudits;
    try {
      serverAudits = await _apiService.fetchAuditsMap();
    } catch (_) {
      serverAudits = null;
    }

    int successCount = 0;
    int alreadySyncedCount = 0;
    int failCount = 0;

    for (var asset in pendingList) {
      final existingAudit = serverAudits?[asset.assetId];
      if (existingAudit != null) {
        asset.applyServerAudit(existingAudit);
        await _dbHelper.saveAudit(asset);
        alreadySyncedCount++;
        continue;
      }

      final isSuccess = await _apiService.submitAudit(asset);
      if (isSuccess) {
        await _dbHelper.updateSyncStatus(asset.assetId, 'synced');
        successCount++;
      } else {
        await _dbHelper.updateSyncStatus(asset.assetId, 'failed');
        failCount++;
      }
    }

    _allAssets = await _dbHelper.getAllAssets();
    _isSyncing = false;
    notifyListeners();

    if (failCount == 0 && alreadySyncedCount == 0) {
      return 'Successfully synced $successCount audit(s).';
    } else if (failCount == 0) {
      return 'Synced: $successCount | Already synced on server: $alreadySyncedCount';
    } else {
      return 'Synced: $successCount | Already synced: $alreadySyncedCount | Failed: $failCount (Check internet & retry)';
    }
  }
}
