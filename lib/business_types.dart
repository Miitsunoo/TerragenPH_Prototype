/// Building blocks for the business catalog: categories, products and the
/// per-type rules the scorer reads. The catalog itself is `business_catalog.dart`.
library;

/// Groups business types in the setup screen.
enum BusinessCategory {
  foodAndBeverage('Food & drink'),
  retail('Retail & shops'),
  services('Personal & business services'),
  healthAndWellness('Health & wellness'),
  education('Education & childcare'),
  automotive('Automotive'),
  hospitality('Lodging & property'),
  industrial('Industrial & office'),
  entertainment('Entertainment'),
  other('Other');

  const BusinessCategory(this.label);

  final String label;

  /// True when the bundled store records (which are all food stores) are
  /// direct competitors of this category.
  bool get isFood => this == foodAndBeverage;
}

/// A product or service the user can pick for a business type.
class ProductOption {
  const ProductOption(this.name, this.studentDemand);

  final String name;

  /// 0..1 — how much of this product's demand comes from students.
  final double studentDemand;
}

class BusinessType {
  const BusinessType({
    required this.id,
    required this.label,
    required this.category,
    required this.preferredLots,
    required this.products,
    this.competitors = const {},
    this.defaultStudentDemand = 0.65,
    this.otherStoreWeight = defaultOtherStoreWeight,
  });

  /// Stable key. For food types it matches `FoodBusiness.type` in the bundled
  /// data (except [otherBusinessId]).
  final String id;
  final String label;
  final BusinessCategory category;

  /// Competition weight by store type in the data. 1.0 means a direct rival.
  final Map<String, double> competitors;

  /// Commercial-space types that suit this business best.
  final Set<String> preferredLots;
  final List<ProductOption> products;
  final double defaultStudentDemand;

  /// How strongly a store that is not listed in [competitors] counts. For
  /// non-food businesses this stands in for general commercial crowding, since
  /// the sample data only lists food stores.
  final double otherStoreWeight;

  bool get isOther => id == otherBusinessId;
}

const String otherBusinessId = 'Other';

/// Weight of an unrelated store in the competition layer.
const double defaultOtherStoreWeight = 0.15;

/// Store types present in the bundled sample data.
const Set<String> knownFoodTypes = {
  'Carinderia',
  'Milk tea shop',
  'Bakery',
  'Fast-food stall',
  'Snack stall',
  'Coffee shop',
};

/// Lot types the app knows about. The bundled sample data has storefronts
/// only; the others can still come from the website.
const Set<String> knownLotTypes = {
  'Storefront',
  'Ground-floor unit',
  'Corner lot',
  'Stall space',
  'Shop-house',
};

/// Kinds of space a user can prefer during setup, in display order.
const List<String> spaceTypeOptions = [
  'Storefronts & Commercial Stalls',
  'Warehouses & Industrial Spaces',
  'Lot-Only & Real Estate Leases/Sales',
];

/// Words in a listing's type or property type that mean each kind of space.
const Map<String, List<String>> _spaceTypeWords = {
  // Ground-floor retail spaces, stalls and commercial units.
  'Storefronts & Commercial Stalls': [
    'storefront',
    'store front',
    'shop-house',
    'shophouse',
    'shop house',
    'ground-floor',
    'ground floor',
    'commercial space',
    'commercial unit',
    'commercial building',
    'retail space',
    'retail unit',
    'stall',
    'booth',
  ],
  // Larger storage, logistics and manufacturing facilities.
  'Warehouses & Industrial Spaces': [
    'warehouse',
    'bodega',
    'storage',
    'industrial',
    'factory',
    'manufacturing',
    'logistics',
  ],
  // Vacant lots for lease or sale, plus income-generating properties.
  'Lot-Only & Real Estate Leases/Sales': [
    'vacant lot',
    'corner lot',
    'raw lot',
    'empty lot',
    'land',
    'apartment',
    'dormitory',
    'dorm',
    'boarding house',
    'condo',
  ],
};

/// The [spaceTypeOptions] a listing belongs to, read from its [type] and its
/// "Property type" detail.
/// An empty set means the listing could not be classified.
Set<String> spaceTypesOf(String type, [String propertyType = '']) {
  final text = '$type / $propertyType'.toLowerCase();
  return {
    for (final entry in _spaceTypeWords.entries)
      if (entry.value.any(text.contains)) entry.key,
  };
}
