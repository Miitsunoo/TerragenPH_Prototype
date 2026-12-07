/// Business catalog: the business types the setup screen offers.
///
/// These are the 14 types from the research walkthrough (Map > Input business
/// type), each with the items it sells, plus "Other business" for anything
/// typed in. Competitor, space-fit and student-demand values are prototype
/// assumptions.
library;

import 'business_types.dart';

const businessTypes = <BusinessType>[
  BusinessType(
    id: 'Eatery',
    label: 'Eatery / Karinderya / Food Stall',
    category: BusinessCategory.foodAndBeverage,
    competitors: {'Carinderia': 1.0, 'Fast-food stall': 0.6, 'Snack stall': 0.3},
    preferredLots: {'Ground-floor unit', 'Shop-house', 'Stall space'},
    products: [
      ProductOption('Rice meals (ulam)', 0.6),
      ProductOption('Silog', 0.8),
      ProductOption('Lugaw / mami', 0.6),
      ProductOption('Grilled / BBQ takeaway', 0.6),
      ProductOption('Street food snacks', 0.9),
      ProductOption('Packed lunches', 0.7),
    ],
    defaultStudentDemand: 0.65,
  ),
  BusinessType(
    id: 'Cafe',
    label: 'Café / Beverage Kiosk',
    category: BusinessCategory.foodAndBeverage,
    competitors: {'Milk tea shop': 1.0, 'Coffee shop': 0.7, 'Snack stall': 0.4, 'Fast-food stall': 0.2},
    preferredLots: {'Stall space', 'Corner lot', 'Ground-floor unit'},
    products: [
      ProductOption('Iced coffee', 0.8),
      ProductOption('Hot coffee', 0.6),
      ProductOption('Milk tea', 0.95),
      ProductOption('Tea drinks', 0.9),
      ProductOption('Fruit shakes / smoothies', 0.85),
      ProductOption('Pastries / snacks', 0.8),
    ],
    defaultStudentDemand: 0.85,
  ),
  BusinessType(
    id: 'Sari-sari store',
    label: 'Sari-Sari Store / Convenience Store',
    category: BusinessCategory.retail,
    competitors: {'Snack stall': 0.3},
    preferredLots: {'Ground-floor unit', 'Shop-house', 'Stall space'},
    products: [
      ProductOption('Canned goods', 0.4),
      ProductOption('Instant noodles', 0.7),
      ProductOption('Snacks', 0.9),
      ProductOption('Bottled drinks', 0.8),
      ProductOption('Sachets', 0.5),
      ProductOption('Eggs', 0.3),
      ProductOption('Condiments', 0.3),
      ProductOption('E-load', 0.7),
    ],
    defaultStudentDemand: 0.5,
  ),
  BusinessType(
    id: 'Mini grocery',
    label: 'Mini-Grocery / General Merchandise',
    category: BusinessCategory.retail,
    competitors: {'Snack stall': 0.2, 'Fast-food stall': 0.15},
    preferredLots: {'Ground-floor unit', 'Corner lot', 'Shop-house'},
    products: [
      ProductOption('Rice', 0.2),
      ProductOption('Frozen meats / poultry', 0.2),
      ProductOption('Dairy / eggs', 0.3),
      ProductOption('Cooking oil', 0.2),
      ProductOption('Canned / packaged groceries', 0.3),
      ProductOption('Household goods', 0.2),
    ],
    defaultStudentDemand: 0.25,
  ),
  BusinessType(
    id: 'Bakery',
    label: 'Bakery / Bakeshop',
    category: BusinessCategory.foodAndBeverage,
    competitors: {'Bakery': 1.0, 'Coffee shop': 0.4, 'Snack stall': 0.3},
    preferredLots: {'Ground-floor unit', 'Shop-house'},
    products: [
      ProductOption('Pan de sal', 0.45),
      ProductOption('Loaf / sliced bread', 0.4),
      ProductOption('Cakes / cupcakes', 0.4),
      ProductOption('Cookies / biscuits', 0.8),
      ProductOption('Pastries', 0.55),
    ],
    defaultStudentDemand: 0.5,
  ),
  BusinessType(
    id: 'Pharmacy',
    label: 'Pharmacy / Drugstore',
    category: BusinessCategory.healthAndWellness,
    preferredLots: {'Ground-floor unit', 'Corner lot', 'Shop-house'},
    products: [
      ProductOption('OTC medicines', 0.3),
      ProductOption('Prescription meds', 0.2),
      ProductOption('Vitamins / supplements', 0.4),
      ProductOption('First-aid supplies', 0.4),
      ProductOption('Hygiene items', 0.5),
    ],
    defaultStudentDemand: 0.3,
  ),
  BusinessType(
    id: 'Water refilling',
    label: 'Water Refilling / LPG Retail',
    category: BusinessCategory.retail,
    preferredLots: {'Ground-floor unit', 'Corner lot'},
    products: [
      ProductOption('Purified / alkaline drinking water gallons', 0.2),
      ProductOption('Water jugs / caps', 0.2),
      ProductOption('Household LPG tanks & refills', 0.1),
    ],
    defaultStudentDemand: 0.15,
  ),
  BusinessType(
    id: 'Hardware',
    label: 'Hardware & Construction Supply',
    category: BusinessCategory.retail,
    preferredLots: {'Corner lot', 'Ground-floor unit', 'Shop-house'},
    products: [
      ProductOption('Cement / hollow blocks / sand', 0.05),
      ProductOption('Nails / fasteners', 0.1),
      ProductOption('Paint / varnish', 0.1),
      ProductOption('PVC / plumbing', 0.05),
      ProductOption('Electrical wires / bulbs', 0.1),
      ProductOption('Tools', 0.15),
    ],
    defaultStudentDemand: 0.1,
  ),
  BusinessType(
    id: 'Auto parts',
    label: 'Auto & Motorcycle Parts / Repair',
    category: BusinessCategory.automotive,
    preferredLots: {'Corner lot', 'Shop-house', 'Ground-floor unit'},
    products: [
      ProductOption('Motor oil / lubricants', 0.1),
      ProductOption('Tires / inner tubes', 0.1),
      ProductOption('Brake pads / parts', 0.1),
      ProductOption('Spark plugs / batteries', 0.1),
      ProductOption('Vulcanizing / repair', 0.1),
    ],
    defaultStudentDemand: 0.08,
  ),
  BusinessType(
    id: 'Office supplies',
    label: 'School & Office Supplies / Printing',
    category: BusinessCategory.retail,
    preferredLots: {'Ground-floor unit', 'Stall space', 'Corner lot'},
    products: [
      ProductOption('Notebooks / paper / pens', 0.95),
      ProductOption('Folders / stationery', 0.9),
      ProductOption('Printing & photocopying', 0.9),
      ProductOption('Layout / tarpaulin / ID services', 0.7),
    ],
    defaultStudentDemand: 0.9,
  ),
  BusinessType(
    id: 'Laundry',
    label: 'Laundry & Garment Care',
    category: BusinessCategory.services,
    preferredLots: {'Ground-floor unit', 'Shop-house', 'Corner lot'},
    products: [
      ProductOption('Wash-dry-fold laundry', 0.3),
      ProductOption('Self-service laundry', 0.35),
      ProductOption('Dry cleaning', 0.2),
      ProductOption('Bulky / comforter wash', 0.2),
    ],
    defaultStudentDemand: 0.4,
  ),
  BusinessType(
    id: 'Salon',
    label: 'Salon / Barbershop / Wellness',
    category: BusinessCategory.services,
    preferredLots: {'Ground-floor unit', 'Shop-house', 'Corner lot'},
    products: [
      ProductOption('Haircuts', 0.5),
      ProductOption('Hair coloring / treatment', 0.4),
      ProductOption('Manicure / pedicure', 0.4),
      ProductOption('Facial / beauty care', 0.4),
      ProductOption('Massage / spa', 0.2),
    ],
    defaultStudentDemand: 0.6,
  ),
  BusinessType(
    id: 'Electronics',
    label: 'Electronics & Gadget Shop',
    category: BusinessCategory.retail,
    preferredLots: {'Ground-floor unit', 'Stall space', 'Corner lot'},
    products: [
      ProductOption('Phone cases / tempered glass', 0.8),
      ProductOption('Chargers / cables', 0.7),
      ProductOption('Earphones / speakers', 0.8),
      ProductOption('Gadget / computer repair', 0.6),
    ],
    defaultStudentDemand: 0.75,
  ),
  BusinessType(
    id: 'Pet supplies',
    label: 'Pet Supplies & Feeds Store',
    category: BusinessCategory.retail,
    preferredLots: {'Ground-floor unit', 'Shop-house'},
    products: [
      ProductOption('Pet food', 0.2),
      ProductOption('Pet treats / grooming / accessories', 0.25),
      ProductOption('Poultry / livestock feeds and supplements', 0.05),
    ],
    defaultStudentDemand: 0.2,
  ),
  BusinessType(
    id: otherBusinessId,
    label: 'Other business',
    category: BusinessCategory.other,
    preferredLots: {},
    products: [],
  ),
];

/// Looks a type up by id; unknown ids fall back to [otherBusinessId].
BusinessType businessTypeById(String id) => businessTypes.firstWhere(
  (type) => type.id == id,
  orElse: () => businessTypes.last,
);
