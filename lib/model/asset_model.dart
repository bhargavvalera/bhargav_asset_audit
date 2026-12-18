class AssetModel {
  final String assetId;
  final String assetCode;
  final String assetName;
  final String category;
  final String location;
  final String rfidTag;
  bool isAudited;
  String? condition; // Good, Damaged, Not Working
  String? remarks;
  String? auditedAt;
  String syncStatus; // none, pending, synced, failed

  AssetModel({
    required this.assetId,
    required this.assetCode,
    required this.assetName,
    required this.category,
    required this.location,
    required this.rfidTag,
    this.isAudited = false,
    this.condition,
    this.remarks,
    this.auditedAt,
    this.syncStatus = 'none',
  });

  // API JSON -> Model
  factory AssetModel.fromJson(Map<String, dynamic> json) {
    final audited = json['isAudited'] == true;
    return AssetModel(
      assetId: json['assetId'].toString(),
      assetCode: json['assetCode'] ?? '',
      assetName: json['assetName'] ?? '',
      category: json['category'] ?? '',
      location: json['location'] ?? '',
      rfidTag: json['rfidTag'] ?? '',
      isAudited: audited,
      syncStatus: audited ? 'synced' : 'none',
    );
  }

  // SQLite Map -> Model
  factory AssetModel.fromMap(Map<String, dynamic> map) {
    return AssetModel(
      assetId: map['assetId'],
      assetCode: map['assetCode'],
      assetName: map['assetName'],
      category: map['category'],
      location: map['location'],
      rfidTag: map['rfidTag'],
      isAudited: map['isAudited'] == 1,
      condition: map['condition'],
      remarks: map['remarks'],
      auditedAt: map['auditedAt'],
      syncStatus: map['syncStatus'] ?? 'none',
    );
  }

  // Model -> SQLite Map
  Map<String, dynamic> toMap() {
    return {
      'assetId': assetId,
      'assetCode': assetCode,
      'assetName': assetName,
      'category': category,
      'location': location,
      'rfidTag': rfidTag,
      'isAudited': isAudited ? 1 : 0,
      'condition': condition,
      'remarks': remarks,
      'auditedAt': auditedAt,
      'syncStatus': syncStatus,
    };
  }

  // Audit POST payload for API
  Map<String, dynamic> toAuditJson() {
    return {
      'assetId': assetId,
      'assetCode': assetCode,
      'condition': condition,
      'remarks': remarks ?? '',
      'auditedAt': auditedAt,
    };
  }
}
