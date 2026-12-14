enum CancellationRequestStatus {
  none,
  pending,
  approved,
  rejected;

  static CancellationRequestStatus fromString(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'pending':
        return CancellationRequestStatus.pending;
      case 'approved':
        return CancellationRequestStatus.approved;
      case 'rejected':
        return CancellationRequestStatus.rejected;
      default:
        return CancellationRequestStatus.none;
    }
  }

  String get apiValue {
    switch (this) {
      case CancellationRequestStatus.pending:
        return 'pending';
      case CancellationRequestStatus.approved:
        return 'approved';
      case CancellationRequestStatus.rejected:
        return 'rejected';
      case CancellationRequestStatus.none:
        return 'none';
    }
  }
}

class CancellationRequestModel {
  static const List<String> predefinedReasons = [
    'Customer not responding',
    'Customer requested cancellation',
    'Wrong address or location unreachable',
    'Technician unavailable / emergency',
    'Service not feasible / missing parts',
    'Other',
  ];

  final String? id;
  final String bookingId;
  final String reason;
  final String? customReason;
  final CancellationRequestStatus status;
  final String? adminReason;
  final String? adminId;
  final DateTime? requestedAt;
  final DateTime? decidedAt;

  const CancellationRequestModel({
    this.id,
    required this.bookingId,
    required this.reason,
    this.customReason,
    required this.status,
    this.adminReason,
    this.adminId,
    this.requestedAt,
    this.decidedAt,
  });

  String get effectiveReason {
    if (reason == 'Other' &&
        customReason != null &&
        customReason!.trim().isNotEmpty) {
      return customReason!.trim();
    }
    return reason;
  }

  factory CancellationRequestModel.fromJson(Map<String, dynamic> json) {
    return CancellationRequestModel(
      id: json['id']?.toString(),
      bookingId: json['booking_id']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      customReason: json['custom_reason']?.toString(),
      status: CancellationRequestStatus.fromString(json['status']?.toString()),
      adminReason: json['admin_reason']?.toString(),
      adminId: json['admin_id']?.toString(),
      requestedAt: json['requested_at'] != null
          ? DateTime.tryParse(json['requested_at'].toString())
          : (json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null),
      decidedAt: json['decided_at'] != null
          ? DateTime.tryParse(json['decided_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'booking_id': bookingId,
      'reason': reason,
      if (customReason != null) 'custom_reason': customReason,
      'status': status.apiValue,
      if (adminReason != null) 'admin_reason': adminReason,
      if (adminId != null) 'admin_id': adminId,
      if (requestedAt != null) 'requested_at': requestedAt!.toIso8601String(),
      if (decidedAt != null) 'decided_at': decidedAt!.toIso8601String(),
    };
  }

  CancellationRequestModel copyWith({
    String? id,
    String? bookingId,
    String? reason,
    String? customReason,
    CancellationRequestStatus? status,
    String? adminReason,
    String? adminId,
    DateTime? requestedAt,
    DateTime? decidedAt,
  }) {
    return CancellationRequestModel(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      reason: reason ?? this.reason,
      customReason: customReason ?? this.customReason,
      status: status ?? this.status,
      adminReason: adminReason ?? this.adminReason,
      adminId: adminId ?? this.adminId,
      requestedAt: requestedAt ?? this.requestedAt,
      decidedAt: decidedAt ?? this.decidedAt,
    );
  }
}
