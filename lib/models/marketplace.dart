import '../core/utils/parsing.dart';

class Outlet {
  final int id;
  final String name;
  final String? description;
  final String outletType;
  final bool acceptsOnlineOrders;
  final String? openingHours;
  final double latitude;
  final double longitude;
  final String? contact;
  final String? email;

  /// Laravel's `text_location` accessor (reverse-geocoded address, or the
  /// raw coordinates as a fallback). The website shows this on outlet cards.
  final String? textLocation;
  final List<String> tags;
  final List<int> tagIds;
  final List<Product> products;

  Outlet({
    required this.id,
    required this.name,
    this.description,
    this.outletType = 'depot',
    this.acceptsOnlineOrders = false,
    this.openingHours,
    required this.latitude,
    required this.longitude,
    this.contact,
    this.email,
    this.textLocation,
    this.tags = const [],
    this.tagIds = const [],
    this.products = const [],
  });

  factory Outlet.fromJson(Map<String, dynamic> json) {
    final rawTags = (json['tags'] as List<dynamic>? ?? []);
    return Outlet(
      id: asInt(json['id']),
      name: json['name'] ?? '',
      description: json['description'],
      outletType: json['outlet_type']?.toString() ?? 'depot',
      acceptsOnlineOrders: json['accepts_online_orders'] == true ||
          json['accepts_online_orders']?.toString() == '1',
      openingHours: json['opening_hours']?.toString(),
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      contact: json['contact']?.toString(),
      email: json['email']?.toString(),
      textLocation: json['text_location']?.toString(),
      tags: rawTags.map((t) => (t as Map)['name'].toString()).toList(),
      tagIds: rawTags.map((t) => asInt((t as Map)['id'])).toList(),
      products: (json['products'] as List<dynamic>? ?? [])
          .map((p) => Product.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Product {
  final int id;
  final int outletId;
  final String name;
  final String? description;
  final double price;
  final String? imagePath;
  final String status;
  final String? adminComments;
  final List<String> tags;
  final Outlet? outlet;

  Product({
    required this.id,
    required this.outletId,
    required this.name,
    this.description,
    required this.price,
    this.imagePath,
    required this.status,
    this.adminComments,
    this.tags = const [],
    this.outlet,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: asInt(json['id']),
        outletId: asInt(json['outlet_id']),
        name: json['name'] ?? '',
        description: json['description'],
        price: asDouble(json['price']),
        imagePath: json['image_path'],
        status: json['status'] ?? 'pending',
        adminComments: json['admin_comments']?.toString(),
        tags: (json['tags'] as List<dynamic>? ?? [])
            .map((t) => t['name'].toString())
            .toList(),
        // Guard against infinite recursion: outlet's own nested 'products'
        // (if present) is dropped here since we never need product->outlet->products.
        outlet: json['outlet'] != null
            ? Outlet.fromJson({...json['outlet'] as Map<String, dynamic>, 'products': []})
            : null,
      );

  /// Website inventory badges: Certified / Pending Review / Rejected.
  String get statusLabel {
    switch (status) {
      case 'approved':
        return 'Certified';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending Review';
    }
  }
}

/// Website marketplace listing (MarketListing) shown on marketplace.browse.
/// This is the same data source used by the Laravel web marketplace and the
/// /api/market-listings mobile API.
class MarketListingItem {
  final int id;
  final String type;
  final String? category;
  final String title;
  final String? description;
  final double? price;
  final String? unit;
  final String status;
  final String? reviewSource;
  final int riskScore;
  final String? rejectionReason;
  final List<Map<String, dynamic>> reviewFindings;
  final String? sellerName;
  final String? outletName;
  final String? sellerDistrict;
  final String? sellerSubcounty;
  final List<String> imagePaths;

  MarketListingItem({
    required this.id,
    required this.type,
    this.category,
    required this.title,
    this.description,
    this.price,
    this.unit,
    required this.status,
    this.reviewSource,
    this.riskScore = 0,
    this.rejectionReason,
    this.reviewFindings = const [],
    this.sellerName,
    this.outletName,
    this.sellerDistrict,
    this.sellerSubcounty,
    this.imagePaths = const [],
  });

  factory MarketListingItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final outlet = json['outlet'] as Map<String, dynamic>?;
    final images = (json['images'] as List<dynamic>? ?? [])
        .map((e) => (e as Map<String, dynamic>)['path']?.toString())
        .whereType<String>()
        .where((p) => p.isNotEmpty)
        .toList();
    return MarketListingItem(
      id: asInt(json['id']),
      type: json['type']?.toString() ?? 'product',
      category: json['category']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      price: asDoubleOrNull(json['price']),
      unit: json['unit']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      reviewSource: json['review_source']?.toString(),
      riskScore: asInt(json['risk_score']),
      rejectionReason: json['rejection_reason']?.toString(),
      reviewFindings: (json['review_findings'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList(),
      sellerName: user?['name']?.toString(),
      outletName: outlet?['name']?.toString() ?? json['depot_name']?.toString(),
      sellerDistrict: user?['district']?.toString(),
      sellerSubcounty: user?['subcounty']?.toString(),
      imagePaths: images,
    );
  }

  /// Depot name for certified inputs; provider name for produce/services.
  String get displaySellerName {
    if (type == 'agricultural_input') {
      return outletName ?? 'FAMA Certified Depot';
    }
    return sellerName ?? 'Verified Seller';
  }

  String get typeLabel {
    switch (type) {
      case 'agricultural_input':
        return 'Certified Input';
      case 'service':
        return 'Extension Service';
      case 'product':
      default:
        return 'Agricultural Product';
    }
  }

  bool get isVeterinary {
    if (type != 'service') return false;
    final hay = '${title.toLowerCase()} ${(description ?? '').toLowerCase()}';
    return hay.contains('vet');
  }

  /// Seller-facing status, matching the web "My Market Listings" labels.
  String get statusLabel {
    switch (status) {
      case 'published':
        return 'Published';
      case 'approved':
        return reviewSource == 'auto' ? 'Auto-approved' : 'Approved';
      case 'rejected':
        return reviewSource == 'auto' ? 'Auto-rejected' : 'Rejected';
      default:
        return 'Pending review';
    }
  }

  bool get isPublished => status == 'published';

  String? get reviewSummary {
    if (rejectionReason != null && rejectionReason!.isNotEmpty) return rejectionReason;
    if (reviewFindings.isEmpty) return null;
    return reviewFindings
        .map((f) => f['message']?.toString() ?? '')
        .where((message) => message.isNotEmpty)
        .join('; ');
  }

  String? get firstImagePath => imagePaths.isNotEmpty ? imagePaths.first : null;
}
