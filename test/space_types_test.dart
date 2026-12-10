import 'package:flutter_test/flutter_test.dart';
import 'package:terragen_ph/business_profile.dart';

void main() {
  test('Listings are sorted into kinds of space', () {
    const shops = 'Storefronts & Commercial Stalls';
    const industrial = 'Warehouses & Industrial Spaces';
    const lots = 'Lot-Only & Real Estate Leases/Sales';
    expect(spaceTypesOf('Storefront'), {shops});
    expect(
      spaceTypesOf('Storefront', 'Commercial Space / Storefront'),
      {shops},
    );
    expect(spaceTypesOf('Stall space'), {shops});
    expect(spaceTypesOf('Warehouse'), {industrial});
    expect(spaceTypesOf('Vacant lot'), {lots});
    expect(spaceTypesOf('Dormitory'), {lots});
    expect(spaceTypesOf('Kiosk'), isEmpty);
    expect(spaceTypeOptions, [shops, industrial, lots]);
    expect(spaceTypesOf('Something else'), isEmpty);
  });

  test('Preferred space filters listings', () {
    final type = businessTypeById('Eatery');
    final any = BusinessProfile(type: type, product: 'Rice meals');
    final stalls = BusinessProfile(
      type: type,
      product: 'Rice meals',
      spaceTypes: {'Storefronts & Commercial Stalls'},
    );
    expect(any.acceptsSpace({'Warehouses & Industrial Spaces'}), isTrue);
    expect(stalls.acceptsSpace({'Storefronts & Commercial Stalls'}), isTrue);
    expect(stalls.acceptsSpace({'Warehouses & Industrial Spaces'}), isFalse);
    expect(stalls.acceptsSpace({}), isTrue); // unclassified stays visible
    expect(
      stalls.copyWith(barangay: 'Malinta').spaceTypes,
      {'Storefronts & Commercial Stalls'},
    );
  });
}
