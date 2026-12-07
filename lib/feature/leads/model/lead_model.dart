class LeadModel {
  String? id;
  String? readableId;
  String? customerName;
  String? customerPhone;
  String? customerEmail;
  String? customerAddress;
  String? providerId;
  String? servicemanId;
  String? zoneId;
  String? serviceName;
  String? serviceImage;
  String? notes;
  String? status;
  String? createdAt;
  String? serviceSchedule;
  String? amount;

  ServicemanInfo? serviceman;
  ZoneInfo? zone;
  ProviderInfo? provider;

  LeadModel({
    this.id,
    this.readableId,
    this.customerName,
    this.customerPhone,
    this.customerEmail,
    this.customerAddress,
    this.providerId,
    this.servicemanId,
    this.zoneId,
    this.serviceName,
    this.serviceImage,
    this.notes,
    this.status,
    this.createdAt,
    this.serviceSchedule,
    this.amount,
    this.serviceman,
    this.zone,
    this.provider,
  });

  static Map<String, dynamic>? getMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return null;
  }

  static String? getString(dynamic value) {
    if (value == null) return null;
    final String result = value.toString().trim();
    return result.isEmpty ? null : result;
  }

  LeadModel.fromJson(Map<String, dynamic> json) {
    final subCategory = getMap(
      json['sub_category'] ?? json['subCategory'],
    );

    final customer = getMap(json['customer']);
    final address = getMap(json['service_address']);

    final dynamic detailData = json['detail'] ?? json['details'];

    Map<String, dynamic>? detail;
    if (detailData is List && detailData.isNotEmpty) {
      detail = getMap(detailData.first);
    } else {
      detail = getMap(detailData);
    }

    final service = getMap(detail?['service']);

    id = getString(json['id']);
    readableId = getString(
      json['readable_id'] ??
          json['readableId'] ??
          json['booking_id'] ??
          json['booking_number'],
    );

    customerName = getString(
      json['customer_name'] ?? customer?['first_name'],
    );
    customerPhone = getString(
      json['customer_phone'] ?? customer?['phone'],
    );
    customerEmail = getString(
      json['customer_email'] ?? customer?['email'],
    );

    customerAddress = getString(
      json['customer_address'] ??
          address?['address'] ??
          address?['address_text'],
    );

    providerId = getString(json['provider_id']);
    servicemanId = getString(json['serviceman_id']);
    zoneId = getString(json['zone_id']);

    serviceName = getString(
      subCategory?['name'] ??
          service?['name'] ??
          json['service_name'],
    );

    serviceImage = getString(
      service?['thumbnail_full_path'] ??
          service?['image_full_path'] ??
          service?['thumbnail'] ??
          service?['image'] ??
          subCategory?['image_full_path'] ??
          subCategory?['image'],
    );

    notes = getString(
      json['notes'] ??
          json['booking_note'] ??
          detail?['description'],
    );

    status = getString(
      json['status'] ?? json['booking_status'],
    );

    createdAt = getString(json['created_at']);
    serviceSchedule = getString(
      json['service_schedule'] ?? json['serviceSchedule'],
    );

    amount = getString(
      json['total_booking_amount'] ??
          json['booking_amount'] ??
          json['total_amount'],
    );

    final servicemanData = getMap(json['serviceman']);
    serviceman = servicemanData != null
        ? ServicemanInfo.fromJson(servicemanData)
        : null;

    final zoneData = getMap(json['zone']);
    zone = zoneData != null ? ZoneInfo.fromJson(zoneData) : null;

    final providerData = getMap(json['provider']);
    provider = providerData != null
        ? ProviderInfo.fromJson(providerData)
        : null;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'readable_id': readableId,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'customer_email': customerEmail,
        'customer_address': customerAddress,
        'provider_id': providerId,
        'serviceman_id': servicemanId,
        'zone_id': zoneId,
        'service_name': serviceName,
        'service_image': serviceImage,
        'notes': notes,
        'status': status,
        'created_at': createdAt,
        'service_schedule': serviceSchedule,
        'total_booking_amount': amount,
      };
}

class ServicemanInfo {
  String? id;
  UserInfo? user;

  ServicemanInfo({this.id, this.user});

  ServicemanInfo.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();

    final userData = LeadModel.getMap(json['user']);
    user = userData != null ? UserInfo.fromJson(userData) : null;
  }
}

class UserInfo {
  String? firstName;
  String? lastName;
  String? phone;
  String? profileImage;

  UserInfo({
    this.firstName,
    this.lastName,
    this.phone,
    this.profileImage,
  });

  UserInfo.fromJson(Map<String, dynamic> json) {
    firstName = json['first_name']?.toString();
    lastName = json['last_name']?.toString();
    phone = json['phone']?.toString();
    profileImage = json['profile_image_full_path']?.toString();
  }

  String get fullName =>
      '${firstName ?? ''} ${lastName ?? ''}'.trim();
}

class ZoneInfo {
  String? id;
  String? name;

  ZoneInfo({this.id, this.name});

  ZoneInfo.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    name = json['name']?.toString();
  }
}

class ProviderInfo {
  String? id;
  OwnerInfo? owner;

  ProviderInfo({this.id, this.owner});

  ProviderInfo.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();

    final ownerData = LeadModel.getMap(json['owner']);
    owner = ownerData != null ? OwnerInfo.fromJson(ownerData) : null;
  }
}

class OwnerInfo {
  String? firstName;
  String? lastName;

  OwnerInfo({this.firstName, this.lastName});

  OwnerInfo.fromJson(Map<String, dynamic> json) {
    firstName = json['first_name']?.toString();
    lastName = json['last_name']?.toString();
  }

  String get fullName =>
      '${firstName ?? ''} ${lastName ?? ''}'.trim();
}
