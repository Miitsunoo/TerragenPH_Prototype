import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'business_profile.dart';
import 'site_data.dart';
import 'site_scoring.dart';

const forest = Color(0xFF12372A);
const moss = Color(0xFF436850);
const sage = Color(0xFFADBC9F);
const mist = Color(0xFFEEF3EA);
const paper = Color(0xFFF8FAF6);
const ink = Color(0xFF17261F);
const mute = Color(0xFF667A6D);
const lime = Color(0xFFCDEB7A);
const line = Color(0xFFDDE6D8);
const stage = Color(0xFFE3EBDD);

void main() {
  runApp(const TerraGenPHApp());
}

typedef CityDataLoader = Future<CityData> Function();

class TerraGenPHApp extends StatelessWidget {
  const TerraGenPHApp({super.key, this.cityDataLoader = CityData.load});

  final CityDataLoader cityDataLoader;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TerraGenPH',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: forest,
          brightness: Brightness.light,
          surface: paper,
        ),
        scaffoldBackgroundColor: paper,
        appBarTheme: const AppBarTheme(
          backgroundColor: paper,
          surfaceTintColor: Colors.transparent,
          foregroundColor: ink,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: ink,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: line),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 68,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: mist,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: moss, width: 1.5),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: forest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      home: _BootstrapPage(cityDataLoader: cityDataLoader),
    );
  }
}

class _BootstrapPage extends StatefulWidget {
  const _BootstrapPage({required this.cityDataLoader});

  final CityDataLoader cityDataLoader;

  @override
  State<_BootstrapPage> createState() => _BootstrapPageState();
}

class _BootstrapPageState extends State<_BootstrapPage> {
  late Future<CityData> _cityFuture;

  @override
  void initState() {
    super.initState();
    _cityFuture = widget.cityDataLoader();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CityData>(
      future: _cityFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: forest, size: 38),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load Valenzuela map data.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: mute, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() {
                        _cityFuture = widget.cityDataLoader();
                      }),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: forest)),
          );
        }
        return _SessionGate(city: snapshot.data!);
      },
    );
  }
}

class _Resident {
  _Resident({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
  });

  String name;
  String email;
  String phone;
  String password;
}

class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.city});

  final CityData city;

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  final _resident = _Resident(
    name: 'Maria Santos',
    email: 'maria.santos@gmail.com',
    phone: '0917 555 0142',
    password: 'password',
  );
  bool _signedIn = false;
  bool _setupDone = false;
  BusinessProfile? _profile;

  void _signIn() => setState(() {
    _signedIn = true;
    _setupDone = false;
  });

  void _signOut() => setState(() {
    _signedIn = false;
    _setupDone = false;
  });

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) {
      return _AuthPage(resident: _resident, onSignedIn: _signIn);
    }
    final profile = _profile;
    if (!_setupDone || profile == null) {
      // Business type, product and (optional) location come first. The last
      // answers are pre-filled so a returning user only has to confirm.
      return _BusinessSetupPage(
        city: widget.city,
        initial: profile,
        onSubmit: (value) => setState(() {
          _profile = value;
          _setupDone = true;
        }),
      );
    }
    return _AppHomePage(
      city: widget.city,
      resident: _resident,
      profile: profile,
      onProfileChanged: (value) => _profile = value,
      onSignOut: _signOut,
    );
  }
}

IconData _businessTypeIcon(String id) => switch (id) {
  'Carinderia' => Icons.restaurant,
  'Milk tea shop' => Icons.local_drink,
  'Bakery' => Icons.bakery_dining,
  'Fast-food stall' => Icons.fastfood,
  'Snack stall' => Icons.lunch_dining,
  'Coffee shop' => Icons.coffee,
  'Restaurant' => Icons.dinner_dining,
  'Dessert shop' => Icons.icecream,
  'Barbecue stall' => Icons.outdoor_grill,
  'Juice bar' => Icons.blender,
  'Catering' => Icons.room_service,
  'Bar & grill' => Icons.sports_bar,
  'Sari-sari store' => Icons.storefront,
  'Mini grocery' => Icons.local_grocery_store,
  'Market stall' => Icons.shopping_basket,
  'Clothing' => Icons.checkroom,
  'School supplies' => Icons.menu_book,
  'Gadgets' => Icons.smartphone,
  'Hardware' => Icons.hardware,
  'Pet shop' => Icons.pets,
  'Gift shop' => Icons.redeem,
  'Water refilling' => Icons.water_drop,
  'Appliances' => Icons.kitchen,
  'Flower shop' => Icons.local_florist,
  'LPG' => Icons.local_gas_station,
  'Laundry' => Icons.local_laundry_service,
  'Salon' => Icons.content_cut,
  'Printing' => Icons.print,
  'Internet cafe' => Icons.computer,
  'Payment center' => Icons.payments,
  'Repair shop' => Icons.build,
  'Tailoring' => Icons.design_services,
  'Spa' => Icons.spa,
  'Photo studio' => Icons.photo_camera,
  'Courier' => Icons.local_shipping,
  'Travel agency' => Icons.flight,
  'Pharmacy' => Icons.local_pharmacy,
  'Clinic' => Icons.medical_services,
  'Diagnostic lab' => Icons.biotech,
  'Optical shop' => Icons.visibility,
  'Veterinary' => Icons.vaccines,
  'Gym' => Icons.fitness_center,
  'Tutorial center' => Icons.school,
  'Learning center' => Icons.child_care,
  'Arts school' => Icons.music_note,
  'Training center' => Icons.drive_eta,
  'Auto repair' => Icons.car_repair,
  'Motorcycle shop' => Icons.two_wheeler,
  'Car wash' => Icons.local_car_wash,
  'Vulcanizing' => Icons.tire_repair,
  'Dormitory' => Icons.bed,
  'Transient house' => Icons.hotel,
  'Apartment' => Icons.apartment,
  'Function hall' => Icons.celebration,
  'Workshop' => Icons.factory,
  'Warehouse' => Icons.warehouse,
  'Logistics hub' => Icons.inventory_2,
  'Co-working' => Icons.work_outline,
  'Recycling' => Icons.recycling,
  'Billiards' => Icons.sports_esports,
  'Karaoke' => Icons.mic,
  'Play cafe' => Icons.toys,
  _ => _categoryIcon(businessTypeById(id).category),
};

IconData _categoryIcon(BusinessCategory category) => switch (category) {
  BusinessCategory.foodAndBeverage => Icons.restaurant,
  BusinessCategory.retail => Icons.shopping_bag_outlined,
  BusinessCategory.services => Icons.handyman,
  BusinessCategory.healthAndWellness => Icons.favorite_border,
  BusinessCategory.education => Icons.school,
  BusinessCategory.automotive => Icons.directions_car,
  BusinessCategory.hospitality => Icons.apartment,
  BusinessCategory.industrial => Icons.factory,
  BusinessCategory.entertainment => Icons.sports_esports,
  BusinessCategory.other => Icons.category_outlined,
};

/// First screen after sign-in: business type (any kind of business), product
/// or service, then an optional preferred barangay. The heatmap is built from
/// these answers, and strong locations outside the preferred barangay are
/// still suggested.
class _BusinessSetupPage extends StatefulWidget {
  const _BusinessSetupPage({
    required this.city,
    required this.onSubmit,
    this.initial,
    this.isEditing = false,
  });

  final CityData city;
  final BusinessProfile? initial;
  final bool isEditing;
  final ValueChanged<BusinessProfile> onSubmit;

  @override
  State<_BusinessSetupPage> createState() => _BusinessSetupPageState();
}

class _BusinessSetupPageState extends State<_BusinessSetupPage> {
  final _productController = TextEditingController();
  final _searchController = TextEditingController();
  BusinessType? _type;
  BusinessCategory _category = BusinessCategory.foodAndBeverage;
  String _query = '';
  String _barangay = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _type = initial.type;
      _category = initial.type.category;
      _productController.text = initial.product;
      _barangay = initial.barangay ?? '';
    }
  }

  @override
  void dispose() {
    _productController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _pickType(BusinessType type) {
    setState(() {
      // Products belong to a business type, so start fresh on a new type.
      if (_type?.id != type.id) _productController.clear();
      _type = type;
      _category = type.category;
      _error = null;
    });
  }

  void _pickProduct(String product) {
    setState(() {
      _productController.text = product;
      _productController.selection = TextSelection.collapsed(
        offset: product.length,
      );
      _error = null;
    });
  }

  void _submit() {
    final type = _type;
    final product = _productController.text.trim();
    if (type == null) {
      setState(() => _error = 'Choose your business type first.');
      return;
    }
    if (product.isEmpty) {
      setState(() => _error = 'Enter the product or service you plan to offer.');
      return;
    }
    widget.onSubmit(
      BusinessProfile(
        type: type,
        product: product,
        barangay: _barangay.isEmpty ? null : _barangay,
      ),
    );
  }

  List<BusinessType> get _matches => searchBusinessTypes(_query);

  /// Types shown as chips: search matches, or the selected category. "Other
  /// business" is always offered last so no business is left out.
  List<BusinessType> get _visibleTypes {
    final other = businessTypeById(otherBusinessId);
    final base = _query.trim().isEmpty
        ? businessTypes.where((type) => type.category == _category).toList()
        : _matches;
    return base.any((type) => type.isOther) ? base : [...base, other];
  }

  @override
  Widget build(BuildContext context) {
    final type = _type;
    final barangays = [...widget.city.barangays]
      ..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      appBar: widget.isEditing
          ? AppBar(title: const Text('Edit your search'))
          : null,
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            if (!widget.isEditing)
              const Padding(
                padding: EdgeInsets.only(bottom: 18),
                child: Row(
                  children: [
                    _BrandMark(size: 30),
                    SizedBox(width: 9),
                    Text(
                      'TerraGenPH',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            const _PageHeading(
              title: 'Set up your search',
              subtitle: 'Tell us what you plan to open. The heatmap is built around your answers.',
            ),
            const _SetupStep(number: '1', title: 'Business type'),
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: 'Search all business types',
                hintText: 'e.g. laundry, pharmacy, dormitory',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),
            if (_query.trim().isEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final category in BusinessCategory.values)
                      if (category != BusinessCategory.other)
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: _CategoryChip(
                            label: category.label,
                            selected: _category == category,
                            onTap: () => setState(() => _category = category),
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in _visibleTypes)
                  ChoiceChip(
                    avatar: Icon(
                      _businessTypeIcon(option.id),
                      size: 18,
                      color: type?.id == option.id ? Colors.white : forest,
                    ),
                    label: Text(option.label),
                    selected: type?.id == option.id,
                    showCheckmark: false,
                    selectedColor: forest,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: type?.id == option.id ? forest : line,
                    ),
                    labelStyle: TextStyle(
                      color: type?.id == option.id ? Colors.white : ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => _pickType(option),
                  ),
              ],
            ),
            if (_query.trim().isNotEmpty && _matches.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'No listed business matches. Choose "Other business" and describe what you will offer.',
                style: TextStyle(color: mute, fontSize: 12, height: 1.45),
              ),
            ],
            const SizedBox(height: 22),
            const _SetupStep(number: '2', title: 'Product or service'),
            TextField(
              controller: _productController,
              enabled: type != null,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                labelText: 'What you will offer',
                hintText: type == null
                    ? 'Choose a business type first'
                    : type.products.isEmpty
                    ? 'Describe your business and what you will offer'
                    : 'e.g. ${type.products.first.name}',
                prefixIcon: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            if (type != null && type.products.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final option in type.products)
                    ActionChip(
                      label: Text(option.name),
                      backgroundColor: mist,
                      side: BorderSide.none,
                      labelStyle: const TextStyle(
                        color: forest,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      onPressed: () => _pickProduct(option.name),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            const _SetupStep(
              number: '3',
              title: 'Preferred location',
              optional: true,
            ),
            DropdownButtonFormField<String>(
              value: _barangay,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Barangay',
                prefixIcon: Icon(Icons.place_outlined),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('Anywhere in Valenzuela'),
                ),
                for (final barangay in barangays)
                  DropdownMenuItem(
                    value: barangay.name,
                    child: Text(barangay.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _barangay = value ?? ''),
            ),
            const SizedBox(height: 8),
            Text(
              _barangay.isEmpty
                  ? 'No location chosen: the heatmap covers all 33 barangays.'
                  : 'The heatmap will favour blocks in and around $_barangay. '
                        'You will still see strong options in other barangays.',
              style: const TextStyle(color: mute, fontSize: 12, height: 1.45),
            ),
            const SizedBox(height: 22),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFC2342C),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: Text(
                  widget.isEditing ? 'Update heatmap' : 'Show my heatmap',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? mist : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? forest : line),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? forest : mute,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.number,
    required this.title,
    this.optional = false,
  });

  final String number;
  final String title;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: forest,
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          if (optional) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: mist,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Optional',
                style: TextStyle(
                  color: mute,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthPage extends StatefulWidget {
  const _AuthPage({required this.resident, required this.onSignedIn});

  final _Resident resident;
  final VoidCallback onSignedIn;

  @override
  State<_AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<_AuthPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _creatingAccount = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.resident.email);
    _passwordController.text = widget.resident.password;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (_creatingAccount) {
      widget.resident
        ..name = _nameController.text.trim()
        ..email = email
        ..phone = _phoneController.text.trim()
        ..password = password;
    } else if (email.toLowerCase() != widget.resident.email.toLowerCase() ||
        password != widget.resident.password) {
      setState(() => _error = 'Email or password is incorrect.');
      return;
    }
    widget.onSignedIn();
  }

  void _toggleAuthMode() {
    setState(() {
      _creatingAccount = !_creatingAccount;
      _error = null;
      _nameController.clear();
      _phoneController.clear();
      _confirmController.clear();
      if (_creatingAccount) {
        _emailController.clear();
        _passwordController.clear();
      } else {
        _emailController.text = widget.resident.email;
        _passwordController.text = widget.resident.password;
      }
    });
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (!email.contains('@') || !email.contains('.') || email.length < 6) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: forest,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_creatingAccount)
                    Expanded(child: _LoginHeatmap())
                  else
                    const Spacer(),
                  Text(
                    _creatingAccount
                        ? 'Start finding your\nnext best location.'
                        : 'Find the corner\nworth opening on.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'See where a food storefront near a Valenzuela school is most likely to do well, scored block by block.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.74),
                      height: 1.45,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        if (_creatingAccount) ...[
                          _AuthField(
                            controller: _nameController,
                            hint: 'Full name',
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? 'Enter your full name.'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        _AuthField(
                          controller: _emailController,
                          hint: 'Email',
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateEmail,
                        ),
                        if (_creatingAccount) ...[
                          const SizedBox(height: 12),
                          _AuthField(
                            controller: _phoneController,
                            hint: 'Mobile number (optional)',
                            keyboardType: TextInputType.phone,
                          ),
                        ],
                        const SizedBox(height: 12),
                        _AuthField(
                          controller: _passwordController,
                          hint: _creatingAccount
                              ? 'Create a password (6+ characters)'
                              : 'Password',
                          obscureText: true,
                          validator: (value) => (value ?? '').length < 6
                              ? 'Password needs at least 6 characters.'
                              : null,
                        ),
                        if (_creatingAccount) ...[
                          const SizedBox(height: 12),
                          _AuthField(
                            controller: _confirmController,
                            hint: 'Confirm password',
                            obscureText: true,
                            validator: (value) =>
                                value != _passwordController.text
                                ? 'Passwords do not match.'
                                : null,
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Color(0xFFFFB4A8),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: lime,
                              foregroundColor: forest,
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: _submit,
                            child: Text(
                              _creatingAccount ? 'Create account' : 'Sign in',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _toggleAuthMode,
                          child: Text(
                            _creatingAccount
                                ? 'Already have an account?  Sign in'
                                : 'New here?  Create an account',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeatmap extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.only(top: 14, bottom: 30),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 9,
        crossAxisSpacing: 5,
        mainAxisSpacing: 5,
      ),
      itemCount: 45,
      itemBuilder: (context, index) {
        final x = index % 9;
        final y = index ~/ 9;
        final t =
            (1 -
                    math.sqrt(math.pow(x - 5.5, 2) + math.pow(y - 1.8, 2)) /
                        5.2 +
                    math.sin(index * 1.7) * 0.08)
                .clamp(0.0, 1.0)
                .toDouble();
        return DecoratedBox(
          decoration: BoxDecoration(
            color: heatColor(t),
            borderRadius: BorderRadius.circular(8),
          ),
        );
      },
    );
  }
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.validator,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF93AA9A)),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.08),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lime),
        ),
        errorStyle: const TextStyle(color: Color(0xFFFFB4A8)),
      ),
    );
  }
}

Color heatColor(double value) {
  const stops = <(double, Color)>[
    (0, Color(0xFF2F5FD0)),
    (0.25, Color(0xFF3FB4D8)),
    (0.5, Color(0xFF8CCF5A)),
    (0.75, Color(0xFFF4C542)),
    (1, Color(0xFFE0372F)),
  ];
  final t = value.clamp(0.0, 1.0).toDouble();
  for (var index = 1; index < stops.length; index++) {
    if (t <= stops[index].$1) {
      final previous = stops[index - 1];
      final next = stops[index];
      final fraction = (t - previous.$1) / (next.$1 - previous.$1);
      return Color.lerp(previous.$2, next.$2, fraction)!;
    }
  }
  return stops.last.$2;
}

class _AppHomePage extends StatefulWidget {
  const _AppHomePage({
    required this.city,
    required this.resident,
    required this.profile,
    required this.onProfileChanged,
    required this.onSignOut,
  });

  final CityData city;
  final _Resident resident;
  final BusinessProfile profile;
  final ValueChanged<BusinessProfile> onProfileChanged;
  final VoidCallback onSignOut;

  @override
  State<_AppHomePage> createState() => _AppHomePageState();
}

class _AppHomePageState extends State<_AppHomePage> {
  int _tabIndex = 0;
  late BusinessProfile _profile;
  late ScoringResult _result;
  late String _selectedId;
  double _schoolRadius = 500;
  bool _useEntropy = true;
  final _customWeights = <double>[40, 30, 30];
  final _layers = <String, bool>{
    'schools': true,
    'businesses': true,
    'lots': true,
  };
  final Map<String, int> _savedSites = {};
  final Map<int, bool> _inquiries = {};
  String _barangayFilter = '';
  bool _sortByLots = false;
  int _openExplanation = 0;
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    _schoolRadius = widget.city.scoringSettings.schoolReachMeters;
    _useEntropy = widget.city.scoringSettings.mode == 'entropy';
    _customWeights.setAll(
      0,
      widget.city.scoringSettings.customWeights.map(
        (weight) => weight.toDouble(),
      ),
    );
    _result = SiteScorer(widget.city).compute(
      schoolRadiusMeters: _schoolRadius,
      useEntropy: _useEntropy,
      customWeights: _customWeights,
      profile: _profile,
    );
    _selectedId = _result.rank().first.id;
    _restoreSavedSites();
  }

  Future<void> _restoreSavedSites() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('savedSites');
      if (saved == null) return;
      final decoded = jsonDecode(saved) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _savedSites
          ..clear()
          ..addAll(decoded.map((key, value) => MapEntry(key, value as int)));
      });
    } catch (error) {
      if (mounted) {
        _showMessage(context, 'Saved sites could not be loaded: $error');
      }
    }
  }

  Future<void> _persistSavedSites() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final persisted = await preferences.setString(
        'savedSites',
        jsonEncode(_savedSites),
      );
      if (!persisted) {
        throw StateError('The device declined the saved-sites update.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(context, 'Saved sites could not be saved: $error');
      }
    }
  }

  void _recalculate() {
    final result = SiteScorer(widget.city).compute(
      schoolRadiusMeters: _schoolRadius,
      useEntropy: _useEntropy,
      customWeights: _customWeights,
      profile: _profile,
    );
    setState(() {
      _result = result;
      if (_result.cell(_selectedId) == null) {
        _selectedId = _result.rank().first.id;
      }
    });
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).push<BusinessProfile>(
      MaterialPageRoute(
        builder: (context) => _BusinessSetupPage(
          city: widget.city,
          initial: _profile,
          isEditing: true,
          onSubmit: (value) => Navigator.of(context).pop(value),
        ),
      ),
    );
    if (updated == null || !mounted) return;
    final result = SiteScorer(widget.city).compute(
      schoolRadiusMeters: _schoolRadius,
      useEntropy: _useEntropy,
      customWeights: _customWeights,
      profile: updated,
    );
    setState(() {
      _profile = updated;
      _result = result;
      _selectedId = result.rank().first.id;
      _tabIndex = 0;
    });
    widget.onProfileChanged(updated);
    _showMessage(context, 'Heatmap updated for ${updated.summary}.');
  }

  void _selectSite(String id) {
    if (_result.cell(id) == null) return;
    setState(() {
      _selectedId = id;
      _tabIndex = 0;
    });
  }

  void _toggleSaved(String id) {
    setState(() {
      if (_savedSites.containsKey(id)) {
        _savedSites.remove(id);
        _showMessage(context, 'Removed from saved sites.');
      } else {
        _savedSites[id] = 0;
        _showMessage(context, 'Saved. Rate it later in Saved sites.');
      }
    });
    unawaited(_persistSavedSites());
  }

  void _rateSite(String id, int rating) {
    setState(() => _savedSites[id] = rating);
    unawaited(_persistSavedSites());
    _showMessage(context, 'Rated $rating of 5.');
  }

  void _showLots(SiteCell cell) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CommercialLotsSheet(
        city: widget.city,
        cell: cell,
        inquiries: _inquiries,
        onInquiry: (index) {
          setState(() => _inquiries[index] = true);
          _showMessage(context, 'Inquiry recorded in this prototype.');
        },
      ),
    );
  }

  Future<void> _showAccount() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _AccountPage(
          resident: widget.resident,
          savedCount: _savedSites.length,
          notificationsEnabled: _notificationsEnabled,
          onResidentChanged: () => setState(() {}),
          onNotificationsChanged: (value) {
            setState(() => _notificationsEnabled = value);
          },
          onSignOut: () {
            Navigator.of(context).pop();
            widget.onSignOut();
          },
          onDeleteAccount: () {
            Navigator.of(context).pop();
            setState(() {
              _savedSites.clear();
              _inquiries.clear();
            });
            unawaited(_persistSavedSites());
            widget.onSignOut();
          },
        ),
      ),
    );
  }

  void _nearestBlock(String barangayName) {
    final barangay = widget.city.barangays.firstWhere(
      (item) => item.name == barangayName,
    );
    final target = Offset(
      barangay.label.dx / gridCellSize,
      barangay.label.dy / gridCellSize,
    );
    final nearest = _result.cells.reduce((a, b) {
      final distanceA = math.sqrt(
        math.pow(a.x + 0.5 - target.dx, 2) + math.pow(a.y + 0.5 - target.dy, 2),
      );
      final distanceB = math.sqrt(
        math.pow(b.x + 0.5 - target.dx, 2) + math.pow(b.y + 0.5 - target.dy, 2),
      );
      return distanceA <= distanceB ? a : b;
    });
    _selectSite(nearest.id);
    _showMessage(context, 'Showing the closest block to $barangayName.');
  }

  @override
  Widget build(BuildContext context) {
    final selected = _result.cell(_selectedId)!;
    final pages = <Widget>[
      _MapPage(
        city: widget.city,
        result: _result,
        selected: selected,
        layers: _layers,
        schoolRadius: _schoolRadius,
        profile: _profile,
        onEditProfile: _editProfile,
        isSaved: _savedSites.containsKey(selected.id),
        onLayerChanged: (layer) => setState(() {
          _layers[layer] = !(_layers[layer] ?? false);
        }),
        onSelectCell: (id) => _selectSite(id),
        onBestSite: () => _selectSite(_result.rank().first.id),
        onOtherLocations: () => setState(() {
          _barangayFilter = '';
          _sortByLots = false;
          _tabIndex = 1;
        }),
        onSaveSite: () => _toggleSaved(selected.id),
        onShowLots: () => _showLots(selected),
      ),
      _RankingPage(
        city: widget.city,
        profile: _profile,
        result: _result,
        barangay: _barangayFilter,
        sortByLots: _sortByLots,
        savedSites: _savedSites,
        onBarangayChanged: (value) => setState(() => _barangayFilter = value),
        onSortChanged: (value) => setState(() => _sortByLots = value),
        onSelect: _selectSite,
        onNearestBlock: _nearestBlock,
      ),
      _ModelPage(
        profile: _profile,
        result: _result,
        useEntropy: _useEntropy,
        customWeights: _customWeights,
        schoolRadius: _schoolRadius,
        openExplanation: _openExplanation,
        onModeChanged: (value) {
          setState(() => _useEntropy = value);
          _recalculate();
        },
        onWeightChanged: (index, value) {
          setState(() => _customWeights[index] = value);
          _recalculate();
        },
        onRadiusChanged: (value) {
          setState(() => _schoolRadius = value);
          _recalculate();
        },
        onExplanationChanged: (index) {
          setState(() {
            _openExplanation = _openExplanation == index ? -1 : index;
          });
        },
      ),
      _SavedPage(
        result: _result,
        savedSites: _savedSites,
        onSelect: _selectSite,
        onRemove: _toggleSaved,
        onRate: _rateSite,
      ),
    ];
    const destinations = <(IconData, IconData, String)>[
      (Icons.map_outlined, Icons.map_rounded, 'Map'),
      (Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'Ranking'),
      (Icons.tune_rounded, Icons.tune_rounded, 'Model'),
      (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const _BrandMark(size: 30),
            const SizedBox(width: 9),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('TerraGenPH'),
                  Text(
                    'Valenzuela City · 33 barangays',
                    style: TextStyle(
                      color: mute,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: _showAccount,
              borderRadius: BorderRadius.circular(24),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: moss,
                foregroundColor: Colors.white,
                child: Text(
                  widget.resident.name.isEmpty
                      ? 'M'
                      : widget.resident.name[0].toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: [
          for (var index = 0; index < destinations.length; index++)
            NavigationDestination(
              icon: Icon(destinations[index].$1),
              selectedIcon: Icon(destinations[index].$2),
              label: destinations[index].$3,
              tooltip: destinations[index].$3,
            ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    const colors = <Color>[
      Color(0xFFE0372F),
      Color(0xFFF4C542),
      Color(0xFF8CCF5A),
      Color(0xFF3FB4D8),
    ];
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: forest,
        borderRadius: BorderRadius.circular(9),
      ),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          for (final color in colors)
            DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapPage extends StatefulWidget {
  const _MapPage({
    required this.city,
    required this.result,
    required this.selected,
    required this.layers,
    required this.schoolRadius,
    required this.profile,
    required this.onEditProfile,
    required this.isSaved,
    required this.onLayerChanged,
    required this.onSelectCell,
    required this.onBestSite,
    required this.onOtherLocations,
    required this.onSaveSite,
    required this.onShowLots,
  });

  final CityData city;
  final ScoringResult result;
  final SiteCell selected;
  final Map<String, bool> layers;
  final double schoolRadius;
  final BusinessProfile profile;
  final VoidCallback onEditProfile;
  final bool isSaved;
  final ValueChanged<String> onLayerChanged;
  final ValueChanged<String> onSelectCell;
  final VoidCallback onBestSite;

  /// Opens the ranking list of other locations (outside the preferred barangay).
  final VoidCallback onOtherLocations;
  final VoidCallback onSaveSite;
  final VoidCallback onShowLots;

  @override
  State<_MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<_MapPage> {
  final _transform = TransformationController();
  Size _viewport = Size.zero;
  String? _lastSelected;

  @override
  void didUpdateWidget(covariant _MapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_lastSelected != widget.selected.id && _viewport != Size.zero) {
      _lastSelected = widget.selected.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelected());
    }
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _centerSelected() {
    if (!mounted || _viewport == Size.zero) return;
    final scale = _transform.value
        .getMaxScaleOnAxis()
        .clamp(1.0, 3.0)
        .toDouble();
    final mapScale = math
        .min(_viewport.width / 360, _viewport.height / 420)
        .toDouble();
    final mapLeft = (_viewport.width - 360 * mapScale) / 2;
    final mapTop = (_viewport.height - 420 * mapScale) / 2;
    final cellCenter = Offset(
      mapLeft + (widget.selected.x + 0.5) * gridCellSize * mapScale,
      mapTop + (widget.selected.y + 0.5) * gridCellSize * mapScale,
    );
    final focal = Offset(_viewport.width / 2, _viewport.height / 2);
    _transform.value = Matrix4.identity()
      ..translate(
        focal.dx - cellCenter.dx * scale,
        focal.dy - cellCenter.dy * scale,
      )
      ..scale(scale);
  }

  void _zoom(double amount) {
    final currentScale = _transform.value.getMaxScaleOnAxis();
    final nextScale = (currentScale + amount).clamp(1.0, 3.0).toDouble();
    final focal = Offset(_viewport.width / 2, _viewport.height / 2);
    final scenePoint = _transform.toScene(focal);
    _transform.value = Matrix4.identity()
      ..translate(
        focal.dx - scenePoint.dx * nextScale,
        focal.dy - scenePoint.dy * nextScale,
      )
      ..scale(nextScale);
  }

  void _tapMap(Offset position, Size size) {
    final mapScale = math.min(size.width / 360, size.height / 420).toDouble();
    final left = (size.width - 360 * mapScale) / 2;
    final top = (size.height - 420 * mapScale) / 2;
    final x = (position.dx - left) / mapScale;
    final y = (position.dy - top) / mapScale;
    final cellX = (x / gridCellSize).floor();
    final cellY = (y / gridCellSize).floor();
    final id = '$cellX-$cellY';
    if (widget.result.cell(id) != null) {
      widget.onSelectCell(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final focus = widget.result.focusBarangay;
    final focusHasBlocks =
        focus != null && widget.result.cells.any((cell) => cell.zone == focus);
    // Blocks outside a preferred barangay are dimmed on the heatmap, so their
    // sheet shows the city-wide score to keep them comparable.
    final isOtherLocation = focusHasBlocks && widget.selected.zone != focus;
    final shownScore = isOtherLocation
        ? widget.selected.openScore
        : widget.selected.score;
    final alternativeIds = {
      for (final cell in widget.result.alternatives()) cell.id,
    };
    final rating = _scoreLabel(shownScore);
    final countReach = widget.schoolRadius / metersPerCell + 0.6;
    int nearby(List<CityPoint> points, double radius) => points
        .where(
          (point) =>
              math.sqrt(
                math.pow(point.cellX - widget.selected.x - 0.5, 2) +
                    math.pow(point.cellY - widget.selected.y - 0.5, 2),
              ) <=
              radius,
        )
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _transform,
                minScale: 1,
                maxScale: 3,
                boundaryMargin: const EdgeInsets.all(120),
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) => _tapMap(
                      details.localPosition,
                      Size(constraints.maxWidth, constraints.maxHeight),
                    ),
                    child: CustomPaint(
                      painter: _CityMapPainter(
                        city: widget.city,
                        cells: widget.result.cells,
                        selected: widget.selected,
                        layers: widget.layers,
                        focusBarangay: widget.result.focusBarangay,
                        alternativeIds: alternativeIds,
                        isDirectCompetitor: widget.profile.isDirectCompetitor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 12,
              right: 12,
              child: _ProfileBanner(
                profile: widget.profile,
                onEdit: widget.onEditProfile,
              ),
            ),
            Positioned(
              top: 62,
              left: 12,
              right: 12,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _LayerChip(
                      label: 'Schools',
                      selected: widget.layers['schools']!,
                      markerColor: forest,
                      onTap: () => widget.onLayerChanged('schools'),
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Food stores',
                      selected: widget.layers['businesses']!,
                      markerColor: Colors.white,
                      outlined: true,
                      onTap: () => widget.onLayerChanged('businesses'),
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Open lots',
                      selected: widget.layers['lots']!,
                      markerColor: lime,
                      outlined: true,
                      onTap: () => widget.onLayerChanged('lots'),
                    ),
                    if (focus != null) ...[
                      const SizedBox(width: 7),
                      _OtherLocationsChip(onTap: widget.onOtherLocations),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 110,
              child: Column(
                children: [
                  _MapControl(icon: Icons.add, onTap: () => _zoom(0.6)),
                  const SizedBox(height: 7),
                  _MapControl(icon: Icons.remove, onTap: () => _zoom(-0.6)),
                  const SizedBox(height: 7),
                  _MapControl(
                    icon: Icons.my_location_outlined,
                    onTap: widget.onBestSite,
                  ),
                ],
              ),
            ),
            Positioned(left: 12, bottom: 258, child: const _ScoreLegend()),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x33244835),
                      blurRadius: 24,
                      offset: Offset(0, -6),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 11),
                        decoration: BoxDecoration(
                          color: line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.selected.id ==
                                          widget.result.rank().first.id
                                      ? (widget.profile.hasLocation
                                            ? 'Top pick near ${widget.profile.barangay}'
                                            : 'Top pick in Valenzuela')
                                      : (isOtherLocation
                                            ? 'Other location option · city-wide score'
                                            : 'Selected block'),
                                  style: const TextStyle(
                                    color: mute,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  'Near ${widget.selected.zone}',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${nearby(widget.city.schools, countReach)} schools · '
                                  '${nearby(widget.city.businesses, countReach)} food stores · '
                                  '${nearby(widget.city.lots, 1.1 * widget.city.scoringSettings.lotReachMeters / 400)} open lots',
                                  style: const TextStyle(
                                    color: mute,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    color: forest,
                                    fontSize: 38,
                                    height: 1,
                                    fontWeight: FontWeight.w800,
                                  ),
                                  children: [
                                    TextSpan(text: '$shownScore'),
                                    const TextSpan(
                                      text: '/100',
                                      style: TextStyle(
                                        color: mute,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              _RatingPill(label: rating.$1, color: rating.$2),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (var index = 0; index < 3; index++)
                        _FactorBar(
                          label: const [
                            'School proximity',
                            'Low competition',
                            'Lot availability',
                          ][index],
                          value: index == 1
                              ? 100 - widget.selected.factors[index]
                              : widget.selected.factors[index],
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          OutlinedButton(
                            onPressed: widget.onSaveSite,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: forest,
                              side: const BorderSide(color: line),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                            ),
                            child: Text(
                              widget.isSaved ? 'Saved ✓' : 'Save site',
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: FilledButton(
                              onPressed: widget.onShowLots,
                              style: FilledButton.styleFrom(
                                backgroundColor: forest,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              child: const Text(
                                'View available commercial space',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CityMapPainter extends CustomPainter {
  const _CityMapPainter({
    required this.city,
    required this.cells,
    required this.selected,
    required this.layers,
    required this.isDirectCompetitor,
    this.focusBarangay,
    this.alternativeIds = const {},
  });

  final CityData city;
  final List<SiteCell> cells;
  final SiteCell selected;
  final Map<String, bool> layers;
  final String? focusBarangay;

  /// Blocks outside the preferred barangay that are suggested as alternatives.
  /// They are drawn at their city-wide heat with an outline.
  final Set<String> alternativeIds;
  final bool Function(String storeType) isDirectCompetitor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(stage, BlendMode.src);
    final scale = math.min(size.width / 360, size.height / 420).toDouble();
    final left = (size.width - 360 * scale) / 2;
    final top = (size.height - 420 * scale) / 2;
    canvas.save();
    canvas.translate(left, top);
    canvas.scale(scale);

    final fill = Paint()..color = const Color(0xFFF3F7EF);
    final border = Paint()
      ..color = const Color(0xFFC4D2BD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final cityPath = Path();
    for (final barangay in city.barangays) {
      for (final ring in barangay.rings) {
        final path = _ringPath(ring);
        cityPath.addPath(path, Offset.zero);
        canvas.drawPath(path, fill);
        canvas.drawPath(path, border);
      }
    }

    canvas.save();
    canvas.clipPath(cityPath);
    for (final cell in cells) {
      final isAlternative = alternativeIds.contains(cell.id);
      final cellRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          cell.x * gridCellSize + 1,
          cell.y * gridCellSize + 1,
          gridCellSize - 2,
          gridCellSize - 2,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        cellRect,
        Paint()
          ..color = heatColor(isAlternative ? cell.openHeat : cell.heat)
              .withValues(
                alpha: focusBarangay == null || isAlternative
                    ? 0.74
                    : 0.74 * (0.4 + 0.6 * cell.fit),
              ),
      );
      if (isAlternative) {
        canvas.drawRRect(
          cellRect,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawRRect(
          cellRect.deflate(1.4),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
      }
    }
    if (layers['schools'] ?? false) {
      for (final school in city.schools) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: school.location, width: 10, height: 10),
            const Radius.circular(2.5),
          ),
          Paint()..color = forest,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: school.location, width: 10, height: 10),
            const Radius.circular(2.5),
          ),
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }
    if (layers['businesses'] ?? false) {
      for (final business in city.businesses) {
        final path = Path()
          ..moveTo(business.location.dx, business.location.dy - 5)
          ..lineTo(business.location.dx + 5, business.location.dy)
          ..lineTo(business.location.dx, business.location.dy + 5)
          ..lineTo(business.location.dx - 5, business.location.dy)
          ..close();
        // Dark diamonds are direct competitors for the chosen business.
        canvas.drawPath(
          path,
          Paint()
            ..color = isDirectCompetitor(business.type) ? ink : Colors.white,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }
    if (layers['lots'] ?? false) {
      for (final lot in city.lots) {
        canvas.drawCircle(lot.location, 4.2, Paint()..color = lime);
        canvas.drawCircle(
          lot.location,
          4.2,
          Paint()
            ..color = forest
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }
    canvas.restore();

    for (final barangay in city.barangays) {
      final text = TextPainter(
        text: TextSpan(
          text: barangay.name,
          style: TextStyle(
            color: forest.withValues(alpha: 0.8),
            fontSize: barangay.isLarge ? 5.6 : 4,
            fontWeight: FontWeight.w600,
            shadows: const [Shadow(color: Colors.white, blurRadius: 2)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(
        canvas,
        Offset(
          barangay.label.dx - text.width / 2,
          barangay.label.dy - text.height / 2,
        ),
      );
    }

    final focus = focusBarangay;
    if (focus != null) {
      final focusPaint = Paint()
        ..color = forest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2;
      for (final barangay in city.barangays) {
        if (barangay.name != focus) continue;
        for (final ring in barangay.rings) {
          canvas.drawPath(_ringPath(ring), focusPaint);
        }
      }
    }

    final cityBorder = Paint()
      ..color = forest.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(cityPath, cityBorder);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          selected.x * gridCellSize + 1,
          selected.y * gridCellSize + 1,
          gridCellSize - 2,
          gridCellSize - 2,
        ),
        const Radius.circular(4),
      ),
      Paint()
        ..color = forest
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.restore();
  }

  Path _ringPath(List<Offset> ring) {
    final path = Path();
    if (ring.isEmpty) return path;
    path.moveTo(ring.first.dx, ring.first.dy);
    for (final point in ring.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _CityMapPainter oldDelegate) => true;
}

class _ProfileBanner extends StatelessWidget {
  const _ProfileBanner({required this.profile, required this.onEdit});

  final BusinessProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      elevation: 2,
      shadowColor: const Color(0x33000000),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 6, 7),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: mist,
                child: Icon(
                  _businessTypeIcon(profile.type.id),
                  size: 17,
                  color: forest,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${profile.product} · ${profile.type.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      profile.hasLocation
                          ? 'Focused on ${profile.barangay}'
                          : 'Anywhere in Valenzuela',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: mute, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'Edit',
                  style: TextStyle(
                    color: forest,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtherLocationsChip extends StatelessWidget {
  const _OtherLocationsChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: lime,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.explore_outlined, size: 14, color: forest),
              SizedBox(width: 5),
              Text(
                'Other locations',
                style: TextStyle(
                  color: forest,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  const _LayerChip({
    required this.label,
    required this.selected,
    required this.markerColor,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final bool selected;
  final Color markerColor;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? forest : Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? forest : line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: markerColor,
                  shape: label == 'Open lots'
                      ? BoxShape.circle
                      : BoxShape.rectangle,
                  border: outlined
                      ? Border.all(
                          color: selected ? Colors.white : ink,
                          width: 1.4,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapControl extends StatelessWidget {
  const _MapControl({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, color: forest, size: 20),
        ),
      ),
    );
  }
}

class _ScoreLegend extends StatelessWidget {
  const _ScoreLegend();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Site score',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          ),
          const SizedBox(height: 6),
          Container(
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF2F5FD0),
                  Color(0xFF3FB4D8),
                  Color(0xFF8CCF5A),
                  Color(0xFFF4C542),
                  Color(0xFFE0372F),
                ],
              ),
            ),
          ),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Lowest',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(fontSize: 9, color: mute),
                ),
              ),
              Expanded(
                child: Text(
                  'Highest',
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.clip,
                  style: TextStyle(fontSize: 9, color: mute),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FactorBar extends StatelessWidget {
  const _FactorBar({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: mute, fontSize: 11.5),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: value / 100,
                minHeight: 7,
                backgroundColor: mist,
                color: moss,
              ),
            ),
          ),
          SizedBox(
            width: 31,
            child: Text(
              '$value',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

(String, Color) _scoreLabel(int score) {
  if (score >= 80) return ('Excellent', const Color(0xFFC2342C));
  if (score >= 60) return ('Strong', const Color(0xFFC99A1C));
  if (score >= 40) return ('Moderate', const Color(0xFF5AA83A));
  return ('Low', const Color(0xFF2F5FD0));
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _RankingPage extends StatelessWidget {
  const _RankingPage({
    required this.city,
    required this.profile,
    required this.result,
    required this.barangay,
    required this.sortByLots,
    required this.savedSites,
    required this.onBarangayChanged,
    required this.onSortChanged,
    required this.onSelect,
    required this.onNearestBlock,
  });

  final CityData city;
  final BusinessProfile profile;
  final ScoringResult result;
  final String barangay;
  final bool sortByLots;
  final Map<String, int> savedSites;
  final ValueChanged<String> onBarangayChanged;
  final ValueChanged<bool> onSortChanged;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onNearestBlock;

  @override
  Widget build(BuildContext context) {
    final list = result
        .rank(byLots: sortByLots, barangay: barangay)
        .take(10)
        .toList();
    final blockCount = result.cells
        .where((cell) => cell.zone == barangay)
        .length;
    // With a preferred barangay, show its best blocks first and then strong
    // options elsewhere, so the user can compare against other locations.
    final focus = result.focusBarangay;
    final sections = barangay.isEmpty && focus != null && !sortByLots;
    final picks = sections ? result.preferredPicks() : const <SiteCell>[];
    final others = sections ? result.alternatives() : const <SiteCell>[];
    final focusHasBlocks =
        focus != null && result.cells.any((cell) => cell.zone == focus);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        _PageHeading(
          title: 'Best blocks',
          subtitle: 'Highest-scoring locations for ${profile.summary}.',
        ),
        DropdownButtonFormField<String>(
          value: barangay,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Barangay',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
          items: [
            const DropdownMenuItem(value: '', child: Text('All 33 barangays')),
            for (final item in [
              ...city.barangays,
            ]..sort((a, b) => a.name.compareTo(b.name)))
              DropdownMenuItem(
                value: item.name,
                child: Text(
                  '${item.name} (${result.cells.where((cell) => cell.zone == item.name).length} blocks)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => onBarangayChanged(value ?? ''),
        ),
        const SizedBox(height: 13),
        if (sections)
          Text(
            'Your preferred barangay comes first, followed by other strong locations across the city. Ranked by TOPSIS closeness to the ideal site.',
            style: const TextStyle(color: mute, fontSize: 13, height: 1.45),
          )
        else if (barangay.isEmpty)
          Text(
            'Top 10 of ${result.cells.length} grid blocks across all 33 barangays. Ranked by TOPSIS closeness to the ideal site.',
            style: const TextStyle(color: mute, fontSize: 13, height: 1.45),
          )
        else if (blockCount > 0)
          Text(
            'Top ${list.length} of $blockCount blocks in $barangay, ranked by TOPSIS closeness.',
            style: const TextStyle(color: mute, fontSize: 13, height: 1.45),
          ),
        const SizedBox(height: 14),
        _SegmentSelector(
          labels: const ['Overall score', 'Most open lots'],
          selectedIndex: sortByLots ? 1 : 0,
          onSelected: (index) => onSortChanged(index == 1),
        ),
        if (barangay.isNotEmpty && blockCount == 0) ...[
          const SizedBox(height: 14),
          _InfoCard(
            title: barangay,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This barangay is smaller than one 500 m block, so no block is centered inside it. You can view the closest block instead.',
                  style: TextStyle(color: mute, fontSize: 13, height: 1.45),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => onNearestBlock(barangay),
                    child: const Text('Show nearest block'),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (sections) ...[
          _ListHeading(
            title: focusHasBlocks
                ? 'In your preferred area: $focus'
                : 'Closest to your preferred area: $focus',
          ),
          for (var index = 0; index < picks.length; index++)
            _RankingTile(
              cell: picks[index],
              rank: index + 1,
              byLots: false,
              saved: savedSites.containsKey(picks[index].id),
              onTap: () => onSelect(picks[index].id),
            ),
          const SizedBox(height: 10),
          const _ListHeading(
            title: 'Other locations to consider',
            subtitle:
                'Strong blocks outside your preferred barangay, one per barangay. Scores here are city-wide, so they are comparable with the whole map.',
          ),
          for (var index = 0; index < others.length; index++)
            _RankingTile(
              cell: others[index],
              rank: index + 1,
              byLots: false,
              useOpenScore: true,
              note: '${others[index].distanceKm.toStringAsFixed(1)} km from $focus',
              saved: savedSites.containsKey(others[index].id),
              onTap: () => onSelect(others[index].id),
            ),
          if (others.isEmpty)
            const _EmptyState(
              title: 'No other strong locations',
              message: 'Try a different business or a wider school reach.',
            ),
        ] else
          for (var index = 0; index < list.length; index++)
            _RankingTile(
              cell: list[index],
              rank: index + 1,
              byLots: sortByLots,
              saved: savedSites.containsKey(list[index].id),
              onTap: () => onSelect(list[index].id),
            ),
        if (list.isEmpty && blockCount > 0)
          const _EmptyState(
            title: 'No blocks found',
            message: 'Try another barangay or ranking option.',
          ),
      ],
    );
  }
}

class _ListHeading extends StatelessWidget {
  const _ListHeading({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                subtitle!,
                style: const TextStyle(color: mute, fontSize: 12, height: 1.4),
              ),
            ),
        ],
      ),
    );
  }
}

class _RankingTile extends StatelessWidget {
  const _RankingTile({
    required this.cell,
    required this.rank,
    required this.byLots,
    required this.saved,
    required this.onTap,
    this.useOpenScore = false,
    this.note,
  });

  final SiteCell cell;
  final int rank;
  final bool byLots;
  final bool saved;
  final VoidCallback onTap;

  /// Show the city-wide score instead of the one dimmed by the preferred
  /// barangay. Used for locations outside that barangay.
  final bool useOpenScore;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final score = byLots
        ? cell.factors[2]
        : (useOpenScore ? cell.openScore : cell.score);
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: heatColor(useOpenScore ? cell.openHeat : cell.heat),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '$score',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$rank. Near ${cell.zone}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${saved ? 'Saved · ' : ''}Block ${cell.blockName}${note == null ? '' : ' · $note'}',
                      style: const TextStyle(color: mute, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (var index = 0; index < 3; index++)
                          Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(
                                right: index == 2 ? 0 : 3,
                              ),
                              decoration: BoxDecoration(
                                color: mist,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor:
                                    (index == 1
                                        ? 100 - cell.factors[index]
                                        : cell.factors[index]) /
                                    100,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: moss,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: mute),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModelPage extends StatelessWidget {
  const _ModelPage({
    required this.profile,
    required this.result,
    required this.useEntropy,
    required this.customWeights,
    required this.schoolRadius,
    required this.openExplanation,
    required this.onModeChanged,
    required this.onWeightChanged,
    required this.onRadiusChanged,
    required this.onExplanationChanged,
  });

  final BusinessProfile profile;
  final ScoringResult result;
  final bool useEntropy;
  final List<double> customWeights;
  final double schoolRadius;
  final int openExplanation;
  final ValueChanged<bool> onModeChanged;
  final void Function(int, double) onWeightChanged;
  final ValueChanged<double> onRadiusChanged;
  final ValueChanged<int> onExplanationChanged;

  @override
  Widget build(BuildContext context) {
    const names = [
      'School proximity',
      'Competition density',
      'Lot availability',
    ];
    const explanations = [
      (
        'Grid the city',
        'Valenzuela is split into blocks about 500 m wide. Each block counts nearby schools, food stores and open lots.',
      ),
      (
        'Weigh the factors',
        'Shannon entropy measures how much each factor tells blocks apart, then turns that into weights.',
      ),
      (
        'Rank with TOPSIS',
        'Each block is compared with an ideal site (near schools, few rivals, many lots) and a worst one. Closer to ideal means a higher score.',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        const _PageHeading(
          title: 'How scores work',
          subtitle: 'Every block is scored on three factors. Choose how much each one matters.',
        ),
        _SegmentSelector(
          labels: const ['Auto (Entropy)', 'My priorities'],
          selectedIndex: useEntropy ? 0 : 1,
          onSelected: (index) => onModeChanged(index == 0),
        ),
        const SizedBox(height: 12),
        _InfoCard(
          title: 'Factor weights',
          child: Column(
            children: [
              for (var index = 0; index < names.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(names[index])),
                          Text(
                            '${(result.weights[index] * 100).round()}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      if (useEntropy)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: LinearProgressIndicator(
                            value: result.weights[index],
                            minHeight: 8,
                            color: moss,
                            backgroundColor: mist,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        )
                      else
                        Slider(
                          value: customWeights[index],
                          min: 5,
                          max: 90,
                          divisions: 17,
                          activeColor: forest,
                          onChanged: (value) => onWeightChanged(index, value),
                        ),
                    ],
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  useEntropy
                      ? 'Shannon entropy gives more weight to factors that vary most across the city.'
                      : 'Adjust your priorities. Weights are rebalanced to total 100%.',
                  style: const TextStyle(
                    color: mute,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
        _InfoCard(
          title: 'Tuned for your business',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProfileFact(
                label: 'Business',
                value: '${profile.product} · ${profile.type.label}',
              ),
              _ProfileFact(
                label: 'Competitors counted',
                value: profile.competitorSummary,
              ),
              _ProfileFact(
                label: 'Student demand',
                value:
                    '${profile.studentDemandLabel} (school weight ×${profile.schoolWeightFactor.toStringAsFixed(1)})',
              ),
              _ProfileFact(
                label: 'Best-fit spaces',
                value: profile.type.preferredLots.isEmpty
                    ? 'All space types'
                    : profile.type.preferredLots.join(', '),
              ),
              _ProfileFact(
                label: 'Location focus',
                value: profile.hasLocation
                    ? '${profile.barangay}: its best block scores 100. Other areas are dimmer on the map, but strong ones are still suggested under Ranking'
                    : 'None, whole city',
              ),
              const Text(
                'On the map, dark diamonds are direct competitors and white ones compete less.',
                style: TextStyle(color: mute, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        _InfoCard(
          title: 'School reach',
          trailing: '${schoolRadius.round()} m',
          child: Column(
            children: [
              Slider(
                value: schoolRadius,
                min: 250,
                max: 1000,
                divisions: 6,
                activeColor: forest,
                onChanged: onRadiusChanged,
              ),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'How far from a school a block still counts as nearby.',
                  style: TextStyle(color: mute, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const _InfoCard(
          title: 'Map data',
          child: Text(
            'Barangay outlines represent Valenzuela City. Schools, food stores and open lots are sample points for this prototype and should be replaced with verified city records.',
            style: TextStyle(color: mute, fontSize: 13, height: 1.5),
          ),
        ),
        _InfoCard(
          title: 'The method',
          child: Column(
            children: [
              for (var index = 0; index < explanations.length; index++)
                _ExplanationRow(
                  title: explanations[index].$1,
                  description: explanations[index].$2,
                  expanded: openExplanation == index,
                  onTap: () => onExplanationChanged(index),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SavedPage extends StatelessWidget {
  const _SavedPage({
    required this.result,
    required this.savedSites,
    required this.onSelect,
    required this.onRemove,
    required this.onRate,
  });

  final ScoringResult result;
  final Map<String, int> savedSites;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onRemove;
  final void Function(String, int) onRate;

  @override
  Widget build(BuildContext context) {
    final cells =
        savedSites.keys
            .map((id) => result.cell(id))
            .whereType<SiteCell>()
            .toList()
          ..sort((a, b) => a.score.compareTo(b.score));
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        const _PageHeading(
          title: 'Saved sites',
          subtitle:
              'Rate the places you visit to keep track of your favorites.',
        ),
        if (cells.isEmpty)
          const _EmptyState(
            title: 'No saved sites yet',
            message: 'Select a block on the map and choose Save site.',
          )
        else
          for (final cell in cells)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => onSelect(cell.id),
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: heatColor(cell.heat),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(
                          '${cell.score}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Near ${cell.zone}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            'Block ${cell.blockName}',
                            style: const TextStyle(color: mute, fontSize: 12),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              for (var star = 1; star <= 5; star++)
                                IconButton(
                                  constraints: const BoxConstraints(
                                    minWidth: 27,
                                    minHeight: 30,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => onRate(cell.id, star),
                                  icon: Icon(
                                    Icons.star_rounded,
                                    size: 20,
                                    color: (savedSites[cell.id] ?? 0) >= star
                                        ? const Color(0xFFE9A92B)
                                        : const Color(0xFFCFD9CA),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove saved site',
                      onPressed: () => onRemove(cell.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: mute,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}

class _ProfileFact extends StatelessWidget {
  const _ProfileFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: mute, fontSize: 11.5)),
          const SizedBox(height: 1),
          Text(
            value,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: mute, fontSize: 13, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _SegmentSelector extends StatelessWidget {
  const _SegmentSelector({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: mist,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(index),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: index == selectedIndex
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: index == selectedIndex
                        ? const [
                            BoxShadow(
                              color: Color(0x2212372A),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[index],
                    style: TextStyle(
                      color: index == selectedIndex ? forest : mute,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.child, this.trailing});

  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (trailing != null)
                  Text(
                    trailing!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 9),
            child,
          ],
        ),
      ),
    );
  }
}

class _ExplanationRow extends StatelessWidget {
  const _ExplanationRow({
    required this.title,
    required this.description,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(expanded ? Icons.remove : Icons.add, size: 20),
              ],
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              description,
              style: const TextStyle(color: mute, fontSize: 13, height: 1.5),
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 18),
      child: Column(
        children: [
          const Icon(Icons.bookmark_border_rounded, size: 43, color: sage),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: mute, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _AccountPage extends StatefulWidget {
  const _AccountPage({
    required this.resident,
    required this.savedCount,
    required this.notificationsEnabled,
    required this.onResidentChanged,
    required this.onNotificationsChanged,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final _Resident resident;
  final int savedCount;
  final bool notificationsEnabled;
  final VoidCallback onResidentChanged;
  final ValueChanged<bool> onNotificationsChanged;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;

  @override
  State<_AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<_AccountPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  bool _confirmDelete = false;
  Timer? _deleteTimer;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.resident.name);
    _emailController = TextEditingController(text: widget.resident.email);
    _phoneController = TextEditingController(text: widget.resident.phone);
  }

  @override
  void dispose() {
    _deleteTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _saveProfile() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty) {
      _showMessage(context, 'Enter your full name.');
      return;
    }
    if (!email.contains('@') || !email.contains('.') || email.length < 6) {
      _showMessage(context, 'Enter a valid email address.');
      return;
    }
    widget.resident
      ..name = name
      ..email = email
      ..phone = _phoneController.text.trim();
    widget.onResidentChanged();
    _showMessage(context, 'Changes saved.');
  }

  void _savePassword() {
    if (_currentPassword.text != widget.resident.password) {
      _showMessage(context, 'Current password is incorrect.');
      return;
    }
    if (_newPassword.text.length < 6) {
      _showMessage(context, 'New password needs at least 6 characters.');
      return;
    }
    widget.resident.password = _newPassword.text;
    _currentPassword.clear();
    _newPassword.clear();
    _showMessage(context, 'Password updated.');
  }

  void _deleteAccount() {
    if (!_confirmDelete) {
      setState(() => _confirmDelete = true);
      _deleteTimer?.cancel();
      _deleteTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _confirmDelete = false);
      });
      _showMessage(context, 'Tap again to confirm account deletion.');
      return;
    }
    widget.resident
      ..name = 'Guest'
      ..email = ''
      ..phone = ''
      ..password = '';
    widget.onDeleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
        ),
        title: const Text('Account information'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: moss,
                foregroundColor: Colors.white,
                child: Text(
                  widget.resident.name.isEmpty
                      ? 'G'
                      : widget.resident.name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.resident.name,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.resident.email,
                      style: const TextStyle(color: mute, fontSize: 13),
                    ),
                    Text(
                      '${widget.savedCount} saved site${widget.savedCount == 1 ? '' : 's'}',
                      style: const TextStyle(color: mute, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _InfoCard(
            title: 'Personal information',
            child: Column(
              children: [
                _AccountField(label: 'Full name', controller: _nameController),
                _AccountField(
                  label: 'Email',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                ),
                _AccountField(
                  label: 'Mobile number',
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveProfile,
                    child: const Text('Save changes'),
                  ),
                ),
              ],
            ),
          ),
          _InfoCard(
            title: 'Password',
            child: Column(
              children: [
                _AccountField(
                  label: 'Current password',
                  controller: _currentPassword,
                  obscureText: true,
                ),
                _AccountField(
                  label: 'New password (6+ characters)',
                  controller: _newPassword,
                  obscureText: true,
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _savePassword,
                    child: const Text('Update password'),
                  ),
                ),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: SwitchListTile(
              value: widget.notificationsEnabled,
              onChanged: widget.onNotificationsChanged,
              activeThumbColor: forest,
              contentPadding: const EdgeInsets.symmetric(horizontal: 15),
              title: const Text(
                'New lot alerts',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Alerts for new spaces near your saved sites.',
                style: TextStyle(fontSize: 12, color: mute),
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: widget.onSignOut,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              foregroundColor: forest,
            ),
            child: const Text('Sign out'),
          ),
          const SizedBox(height: 9),
          TextButton(
            onPressed: _deleteAccount,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFB3382C),
              backgroundColor: const Color(0xFFFBECEB),
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: Text(
              _confirmDelete
                  ? 'Tap again to delete your account'
                  : 'Delete account',
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountField extends StatelessWidget {
  const _AccountField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}

class _CommercialLotsSheet extends StatelessWidget {
  const _CommercialLotsSheet({
    required this.city,
    required this.cell,
    required this.inquiries,
    required this.onInquiry,
  });

  final CityData city;
  final SiteCell cell;
  final Map<int, bool> inquiries;
  final ValueChanged<int> onInquiry;

  @override
  Widget build(BuildContext context) {
    final centerX = cell.x + 0.5;
    final centerY = cell.y + 0.5;
    final listings = city.lots.indexed.map((entry) {
      final distance = math.sqrt(
        math.pow(entry.$2.cellX - centerX, 2) +
            math.pow(entry.$2.cellY - centerY, 2),
      );
      return (
        lot: entry.$2,
        index: entry.$1,
        meters: (distance * metersPerCell / 10).round() * 10,
      );
    }).toList()..sort((a, b) => a.meters.compareTo(b.meters));
    final nearby = listings.where((item) => item.meters <= 750).toList();
    final shown = nearby.isNotEmpty ? nearby : listings.take(3).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.48,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 12),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Available commercial space',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              nearby.isNotEmpty
                                  ? '${shown.length} listing${shown.length == 1 ? '' : 's'} within 750 m of the block near ${cell.zone}'
                                  : 'Nothing within 750 m of the block near ${cell.zone}. Showing the 3 closest.',
                              style: const TextStyle(
                                color: mute,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                itemCount: shown.length,
                itemBuilder: (context, index) {
                  final listing = shown[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 11),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      listing.lot.type,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${listing.lot.barangay}, ${listing.meters} m away',
                                      style: const TextStyle(
                                        color: mute,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '₱${_formatAmount(listing.lot.rentPerMonth)}',
                                style: const TextStyle(
                                  color: forest,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.only(top: 5),
                                child: Text(
                                  '/mo',
                                  style: TextStyle(color: mute, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _ListingTag('${listing.lot.areaSqm} sqm'),
                                _ListingTag(listing.lot.feature),
                              ],
                            ),
                          ),
                          const SizedBox(height: 11),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Listed by ${listing.lot.owner}',
                                  style: const TextStyle(
                                    color: mute,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              FilledButton(
                                onPressed: inquiries[listing.index] == true
                                    ? null
                                    : () => onInquiry(listing.index),
                                style: FilledButton.styleFrom(
                                  backgroundColor: forest,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 9,
                                  ),
                                ),
                                child: Text(
                                  inquiries[listing.index] == true
                                      ? 'Inquiry sent'
                                      : 'Send inquiry',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListingTag extends StatelessWidget {
  const _ListingTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: mist,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: const TextStyle(
            color: moss,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

String _formatAmount(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write(',');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
