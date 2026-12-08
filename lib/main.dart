import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:shared_preferences/shared_preferences.dart';

import 'area_info.dart';
import 'business_profile.dart';
import 'inquiry_service.dart';
import 'site_compare.dart';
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
      // Business type, product and location come first. The last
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
  'Eatery' => Icons.restaurant,
  'Cafe' => Icons.local_cafe,
  'Sari-sari store' => Icons.storefront,
  'Mini grocery' => Icons.local_grocery_store,
  'Bakery' => Icons.bakery_dining,
  'Pharmacy' => Icons.local_pharmacy,
  'Water refilling' => Icons.water_drop,
  'Hardware' => Icons.hardware,
  'Auto parts' => Icons.car_repair,
  'Office supplies' => Icons.print,
  'Laundry' => Icons.local_laundry_service,
  'Salon' => Icons.content_cut,
  'Electronics' => Icons.smartphone,
  'Pet supplies' => Icons.pets,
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
/// or service, then a preferred barangay. The heatmap is built from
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
  /// Text for typing one more item to sell.
  final _productController = TextEditingController();

  /// The items chosen so far, recommended or typed.
  final List<String> _items = [];
  final _searchController = TextEditingController();
  BusinessType? _type;
  String _query = '';
  String _barangay = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _type = initial.type;
      _items.addAll(initial.products);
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
      // Items belong to a business type, so start fresh on a new type.
      if (_type?.id != type.id) {
        _items.clear();
        _productController.clear();
      }
      _type = type;
      _error = null;
    });
  }

  bool _hasItem(String name) =>
      _items.any((item) => item.toLowerCase() == name.toLowerCase());

  void _toggleItem(String name) {
    setState(() {
      if (_hasItem(name)) {
        _items.removeWhere((item) => item.toLowerCase() == name.toLowerCase());
      } else {
        _items.add(name);
      }
      _error = null;
    });
  }

  /// Adds what was typed as one more item to sell.
  void _addTypedItem() {
    final text = _productController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      if (!_hasItem(text)) _items.add(text);
      _productController.clear();
      _error = null;
    });
  }

  /// True when every item recommended for the chosen business is selected.
  bool get _allRecommended {
    final recommended = _type?.products ?? const <ProductOption>[];
    return recommended.isNotEmpty &&
        recommended.every((option) => _hasItem(option.name));
  }

  /// Selects every recommended item, or clears them all when they are
  /// already selected. Items the user typed are kept either way.
  void _toggleAllRecommended() {
    final recommended = _type?.products ?? const <ProductOption>[];
    setState(() {
      if (_allRecommended) {
        for (final option in recommended) {
          _items.removeWhere(
            (item) => item.toLowerCase() == option.name.toLowerCase(),
          );
        }
      } else {
        for (final option in recommended) {
          if (!_hasItem(option.name)) _items.add(option.name);
        }
      }
      _error = null;
    });
  }

  /// Items the user typed (not among the recommended ones).
  List<String> get _customItems {
    final recommended = {
      for (final option in _type?.products ?? const <ProductOption>[])
        option.name.toLowerCase(),
    };
    return [
      for (final item in _items)
        if (!recommended.contains(item.toLowerCase())) item,
    ];
  }

  void _submit() {
    final type = _type;
    // Text typed but not yet added still counts.
    _addTypedItem();
    if (type == null) {
      setState(() => _error = 'Choose your business type first.');
      return;
    }
    if (_items.isEmpty) {
      setState(
        () => _error = 'Choose or add at least one item you plan to sell.',
      );
      return;
    }
    widget.onSubmit(
      BusinessProfile(
        type: type,
        products: List.of(_items),
        barangay: _barangay.isEmpty ? null : _barangay,
      ),
    );
  }

  List<BusinessType> get _matches => searchBusinessTypes(_query);

  /// Types shown as chips: every business type, or the search matches. "Other
  /// business" is always offered last so no business is left out.
  List<BusinessType> get _visibleTypes {
    final other = businessTypeById(otherBusinessId);
    final base = _query.trim().isEmpty ? businessTypes : _matches;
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
                labelText: 'Pick a business type or search',
                hintText: 'e.g. bakery, pharmacy, laundry',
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
            const _SetupStep(number: '2', title: 'Items to be sold'),
            if (type != null && type.products.isNotEmpty) ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Recommended for this business',
                      style: TextStyle(color: mute, fontSize: 12.5),
                    ),
                  ),
                  TextButton(
                    onPressed: _toggleAllRecommended,
                    style: TextButton.styleFrom(
                      foregroundColor: forest,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      _allRecommended ? 'Clear all' : 'Select all',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final option in type.products)
                    FilterChip(
                      label: Text(option.name),
                      selected: _hasItem(option.name),
                      showCheckmark: true,
                      checkmarkColor: forest,
                      selectedColor: mist,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: _hasItem(option.name) ? forest : line,
                      ),
                      labelStyle: const TextStyle(
                        color: forest,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => _toggleItem(option.name),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (_customItems.isNotEmpty) ...[
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final item in _customItems)
                    InputChip(
                      label: Text(item),
                      backgroundColor: mist,
                      side: BorderSide.none,
                      labelStyle: const TextStyle(
                        color: forest,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      onDeleted: () => _toggleItem(item),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _productController,
              enabled: type != null,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _addTypedItem(),
              decoration: InputDecoration(
                labelText: type != null && type.products.isNotEmpty
                    ? 'Add another item'
                    : 'What you will offer',
                hintText: type == null
                    ? 'Choose a business type first'
                    : type.products.isEmpty
                    ? 'Describe what you will offer'
                    : 'Type your own item',
                prefixIcon: const Icon(Icons.shopping_bag_outlined),
                suffixIcon: IconButton(
                  tooltip: 'Add item',
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  onPressed: type == null ? null : _addTypedItem,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _items.isEmpty
                  ? 'Choose at least one item. You can sell several.'
                  : '${_items.length} item${_items.length == 1 ? '' : 's'} selected',
              style: const TextStyle(color: mute, fontSize: 12, height: 1.45),
            ),
            const SizedBox(height: 22),
            const _SetupStep(number: '3', title: 'Preferred location'),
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

class _SetupStep extends StatelessWidget {
  const _SetupStep({
    required this.number,
    required this.title,
  });

  final String number;
  final String title;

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

  Future<void> _forgotPassword() async {
    final newPassword = await showDialog<String>(
      context: context,
      builder: (context) => _ResetPasswordDialog(resident: widget.resident),
    );
    if (newPassword == null || !mounted) return;
    setState(() {
      widget.resident.password = newPassword;
      _passwordController.text = newPassword;
      _emailController.text = widget.resident.email;
      _error = null;
    });
    _showMessage(context, 'Password updated. You can sign in now.');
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
                    'See where your business is most likely to do well in Valenzuela, scored block by block.',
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
                        if (!_creatingAccount)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _forgotPassword,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                minimumSize: const Size(0, 32),
                              ),
                              child: const Text(
                                'Forgot password?',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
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

/// Prototype password reset. There is no backend yet, so no email is sent:
/// the person confirms the account email and chooses a new password.
class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.resident});

  final _Resident resident;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_email.text.trim().toLowerCase() !=
        widget.resident.email.toLowerCase()) {
      setState(() => _error = 'No account uses that email.');
    } else if (_password.text.length < 6) {
      setState(() => _error = 'Password needs at least 6 characters.');
    } else if (_password.text != _confirm.text) {
      setState(() => _error = 'Passwords do not match.');
    } else {
      Navigator.of(context).pop(_password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Forgot password'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Prototype: no email is sent. Enter your account email and choose a new password.',
              style: TextStyle(color: mute, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Account email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB3382C), fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: forest),
          child: const Text('Update password'),
        ),
      ],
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
    'heatmap': true,
    'schools': true,
    'traffic': true,
    'businesses': true,
    'lots': true,
  };
  String? _selectedCategoryFilter;
  bool _hazardScreening = true;

  /// Listing (index into the city's lots) pinned on the map, if any.
  int? _focusedLot;

  /// Listings (indexes into the city's lots) the user saved.
  final Set<int> _savedListings = {};

  /// Blocks added to the Compare tab, in the order they were added.
  final List<String> _compareIds = [];

  /// Foot-traffic kinds the user chose to count. Null means all of them.
  Set<TrafficKind>? _sources;
  final Map<String, int> _savedSites = {};
  final Map<int, bool> _inquiries = {};

  /// Firestore document ID of each sent inquiry, by listing index.
  final Map<int, String> _inquiryDocs = {};
  final Set<int> _inquiryBusy = {};

  /// Chat messages sent from this device that the website has not delivered
  /// yet, by inquiry document ID. They show as "Sending…" until the thread
  /// published by the website contains them.
  final Map<String, List<ChatMessage>> _pendingChat = {};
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
    _result = _score(_profile);
    _selectedId = _result.best.id;
    _restoreSavedSites();
    _restoreInquiries();
  }

  ScoringResult _score(BusinessProfile profile) =>
      SiteScorer(widget.city).compute(
        schoolRadiusMeters: _schoolRadius,
        useEntropy: _useEntropy,
        customWeights: _customWeights,
        profile: profile,
        hazardScreening: _hazardScreening,
        trafficKinds: _sources,
      );

  void _setHazardScreening(bool value) {
    setState(() => _hazardScreening = value);
    _recalculate();
  }

  void _toggleSource(TrafficKind kind) {
    final all = _profile.trafficKinds.toSet();
    final current = _sources ?? all;
    final next = current.contains(kind)
        ? ({...current}..remove(kind))
        : {...current, kind};
    if (next.isEmpty) {
      _showMessage(context, 'Keep at least one foot-traffic source.');
      return;
    }
    setState(() => _sources = next.length == all.length ? null : next);
    _recalculate();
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

  /// Sent inquiries survive restarts so the chat keeps working. The map is
  /// website listing ID to inquiry document ID.
  Future<void> _restoreInquiries() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('inquiryDocs');
      if (saved == null) return;
      final decoded = jsonDecode(saved) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        for (final entry in decoded.entries) {
          final index = widget.city.lots.indexWhere(
            (lot) => lot.id == entry.key,
          );
          if (index < 0) continue;
          _inquiries[index] = true;
          _inquiryDocs[index] = '${entry.value}';
        }
      });
    } catch (_) {
      // A damaged cache only means old inquiries are not shown again.
    }
  }

  Future<void> _persistInquiries() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final lots = widget.city.lots;
      await preferences.setString(
        'inquiryDocs',
        jsonEncode({
          for (final entry in _inquiryDocs.entries)
            if (entry.key >= 0 && entry.key < lots.length)
              lots[entry.key].id: entry.value,
        }),
      );
    } catch (_) {}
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
    final result = _score(_profile);
    setState(() {
      _result = result;
      if (_result.cell(_selectedId) == null) {
        _selectedId = _result.best.id;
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
    _sources = null;
    final result = _score(updated);
    setState(() {
      _profile = updated;
      _result = result;
      _selectedId = result.best.id;
      _tabIndex = 0;
    });
    widget.onProfileChanged(updated);
    _showMessage(context, 'Heatmap updated for ${updated.summary}.');
  }

  /// Opens the map and drops a pin on the listing's exact location.
  void _showListingOnMap(int index) {
    final lot = widget.city.lots[index];
    final cellId = '${lot.cellX.floor()}-${lot.cellY.floor()}';
    setState(() {
      _layers['lots'] = true;
      _focusedLot = index;
      if (_result.cell(cellId) != null) _selectedId = cellId;
      _tabIndex = 0;
    });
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

  void _toggleCompare(String id) {
    final String message;
    if (_compareIds.contains(id)) {
      _compareIds.remove(id);
      message = 'Removed from comparison.';
    } else if (_compareIds.length >= maxCompareSites) {
      message = 'Compare up to $maxCompareSites sites. Remove one first.';
    } else {
      _compareIds.add(id);
      message = _compareIds.length < 2
          ? 'Added. Pick one more to compare.'
          : 'Added. Open the Compare tab.';
    }
    setState(() {});
    _showMessage(context, message);
  }

  /// Saves every block in the comparison to Saved sites.
  void _saveComparison() {
    final added = _compareIds
        .where((id) => !_savedSites.containsKey(id))
        .toList();
    setState(() {
      for (final id in added) {
        _savedSites[id] = 0;
      }
    });
    unawaited(_persistSavedSites());
    _showMessage(
      context,
      added.isEmpty
          ? 'These sites are already saved.'
          : 'Saved ${added.length} site${added.length == 1 ? '' : 's'}. Find them in Saved.',
    );
  }

  /// Back to the map to pick another block for the comparison.
  void _addComparisonLocation() {
    setState(() => _tabIndex = 0);
    _showMessage(
      context,
      _compareIds.length >= maxCompareSites
          ? 'Remove a site from Compare first, then pick another block.'
          : 'Tap a block on the map, then choose Compare this site.',
    );
  }

  void _removeFromCompare(String id) =>
      setState(() => _compareIds.remove(id));

  void _compareTopPicks() => setState(() {
    _compareIds
      ..clear()
      ..addAll(_result.rank().take(maxCompareSites).map((cell) => cell.id));
  });

  void _compareSavedSites() {
    final ids = _savedSites.keys
        .where((id) => _result.cell(id) != null)
        .take(maxCompareSites)
        .toList();
    if (ids.isEmpty) {
      _showMessage(context, 'No saved sites yet.');
      return;
    }
    setState(() {
      _compareIds
        ..clear()
        ..addAll(ids);
    });
  }

  void _rateSite(String id, int rating) {
    setState(() => _savedSites[id] = rating);
    unawaited(_persistSavedSites());
    _showMessage(context, 'Rated $rating of 5.');
  }

  /// Opens the scoring and safety settings (the old Model tab) from the map.
  void _openModel() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => StatefulBuilder(
          builder: (context, setRoute) {
            // The handlers update this screen's state; the page refreshes too.
            void then(VoidCallback action) {
              action();
              setRoute(() {});
            }

            return Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Back',
                ),
                title: const Text('Scoring and safety'),
              ),
              body: _ModelPage(
                profile: _profile,
                result: _result,
                useEntropy: _useEntropy,
                customWeights: _customWeights,
                schoolRadius: _schoolRadius,
                hazardScreening: _hazardScreening,
                sources: _sources,
                onHazardScreeningChanged: (value) =>
                    then(() => _setHazardScreening(value)),
                onSourceToggled: (kind) => then(() => _toggleSource(kind)),
                openExplanation: _openExplanation,
                onModeChanged: (value) => then(() {
                  setState(() => _useEntropy = value);
                  _recalculate();
                }),
                onWeightChanged: (index, value) => then(() {
                  setState(() => _customWeights[index] = value);
                  _recalculate();
                }),
                onRadiusChanged: (value) => then(() {
                  setState(() => _schoolRadius = value);
                  _recalculate();
                }),
                onExplanationChanged: (index) => then(() {
                  setState(() {
                    _openExplanation = _openExplanation == index ? -1 : index;
                  });
                }),
              ),
            );
          },
        ),
      ),
    );
  }

  void _toggleListing(int index) {
    setState(() {
      if (!_savedListings.remove(index)) _savedListings.add(index);
    });
  }

  /// Sends (or withdraws) an inquiry. It goes to the website through Firestore
  /// and shows up in the space owner's portal.
  Future<void> _setInquiry(int index, bool sent) async {
    if (_inquiryBusy.contains(index)) return;
    final lots = widget.city.lots;
    if (index < 0 || index >= lots.length) return;
    final lot = lots[index];
    final lotId = int.tryParse(lot.id);
    if (lotId == null) {
      _showMessage(context, 'This listing cannot receive inquiries yet.');
      return;
    }
    _inquiryBusy.add(index);
    try {
      if (sent) {
        final resident = widget.resident;
        final message =
            "Hi, I'm interested in your ${lot.type.toLowerCase()} in "
            '${lot.barangay}. I plan to open a '
            '${_profile.offerLabel.toLowerCase()}. Is it still available?';
        final docId = await InquiryService.send(
          lotId: lotId,
          name: resident.name,
          email: resident.email,
          phone: resident.phone,
          message: message,
        );
        _inquiryDocs[index] = docId;
        // The first message uses the inquiry's own ID in the website thread.
        _pendingChat[docId] = [
          ChatMessage(
            id: docId,
            fromOwner: false,
            body: message,
            sentAt: DateTime.now(),
          ),
        ];
        unawaited(_persistInquiries());
      } else {
        final docId = _inquiryDocs[index];
        if (docId != null) await InquiryService.withdraw(docId);
        _inquiryDocs.remove(index);
        if (docId != null) _pendingChat.remove(docId);
        unawaited(_persistInquiries());
      }
      if (!mounted) return;
      setState(() => _inquiries[index] = sent);
      _showMessage(
        context,
        sent ? 'Inquiry sent to ${lot.owner}.' : 'Inquiry unsent.',
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        context,
        sent
            ? 'Could not send the inquiry. Check your connection and try again.'
            : 'This inquiry was already delivered to the owner, so it '
                  'cannot be unsent.',
      );
    } finally {
      _inquiryBusy.remove(index);
    }
  }

  void _deleteInquiry(int index) => setState(() {
    _inquiries.remove(index);
    final docId = _inquiryDocs.remove(index);
    if (docId != null) _pendingChat.remove(docId);
    unawaited(_persistInquiries());
  });

  void _openChat(int index) {
    final docId = _inquiryDocs[index];
    if (docId == null) {
      _showMessage(context, 'Send the inquiry first to start a chat.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _InquiryChatPage(
          lot: widget.city.lots[index],
          docId: docId,
          pending: _pendingChat.putIfAbsent(docId, () => []),
        ),
      ),
    );
  }

  void _showLots(SiteCell cell) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // The sheet is built once, so it rebuilds itself after each change.
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => _CommercialLotsSheet(
          city: widget.city,
          cell: cell,
          inquiries: _inquiries,
          savedListings: _savedListings,
          onSetInquiry: (index, sent) async {
            await _setInquiry(index, sent);
            setSheet(() {});
          },
          onSaveListing: (index) {
            _toggleListing(index);
            setSheet(() {});
          },
          onShowOnMap: (index) {
            Navigator.of(context).pop();
            _showListingOnMap(index);
          },
          onSelectCategoryFilter: (category) {
            Navigator.of(context).pop();
            setState(() {
              _selectedCategoryFilter = category;
              _tabIndex = 0;
            });
          },
        ),
      ),
    );
  }

  /// Shows how many blocks wait on the Compare tab (the second destination).
  Widget _withCompareBadge(int index, Widget icon) =>
      index == 1 && _compareIds.isNotEmpty
      ? Badge(label: Text('${_compareIds.length}'), child: icon)
      : icon;

  @override
  Widget build(BuildContext context) {
    final selected = _result.cell(_selectedId)!;
    final pages = <Widget>[
      _MapPage(
        city: widget.city,
        result: _result,
        selected: selected,
        layers: _layers,
        categoryFilter: _selectedCategoryFilter,
        onClearCategoryFilter: () => setState(() => _selectedCategoryFilter = null),
        onSelectCategoryFilter: (category) => setState(() {
          _selectedCategoryFilter = category;
        }),
        schoolRadius: _schoolRadius,
        profile: _profile,
        hazardScreening: _hazardScreening,
        sources: _sources,
        onToggleHazards: () => _setHazardScreening(!_hazardScreening),
        onOpenModel: _openModel,
        onEditProfile: _editProfile,
        isSaved: _savedSites.containsKey(selected.id),
        onLayerChanged: (layer) => setState(() {
          _layers[layer] = !(_layers[layer] ?? false);
        }),
        focusedLot: _focusedLot == null
            ? null
            : widget.city.lots[_focusedLot!],
        onSelectCell: (id) {
          _focusedLot = null;
          _selectSite(id);
        },
        onBestSite: () => _selectSite(_result.best.id),
        onSaveSite: () => _toggleSaved(selected.id),
        compareCount: _compareIds.length,
        isComparing: _compareIds.contains(selected.id),
        onToggleCompare: () => _toggleCompare(selected.id),
        onShowLots: () => _showLots(selected),
      ),
      _ComparePage(
        city: widget.city,
        result: _result,
        profile: _profile,
        hazardScreening: _hazardScreening,
        sources: _sources,
        schoolRadius: _schoolRadius,
        ids: _compareIds,
        onRemove: _removeFromCompare,
        onTopPicks: _compareTopPicks,
        onSavedSites: _compareSavedSites,
        onShowOnMap: _selectSite,
        onSaveAnalysis: _saveComparison,
        onAddLocation: _addComparisonLocation,
      ),
      _MessagePage(
        city: widget.city,
        inquiries: _inquiries,
        savedListings: _savedListings,
        onToggleListing: _toggleListing,
        onSetInquiry: _setInquiry,
        onDeleteInquiry: _deleteInquiry,
        onOpenChat: _openChat,
        onShowOnMap: _showListingOnMap,
        onSelectCategoryFilter: (category) {
          setState(() {
            _selectedCategoryFilter = category;
            _tabIndex = 0;
          });
        },
      ),
      _SavedPage(
        city: widget.city,
        result: _result,
        savedSites: _savedSites,
        savedListings: _savedListings,
        inquiries: _inquiries,
        onSelect: _selectSite,
        onRemove: _toggleSaved,
        onRate: _rateSite,
        onRemoveListing: _toggleListing,
        onSetInquiry: _setInquiry,
        onShowOnMap: _showListingOnMap,
        onSelectCategoryFilter: (category) {
          setState(() {
            _selectedCategoryFilter = category;
            _tabIndex = 0;
          });
        },
      ),
      _AccountPage(
        embedded: true,
        resident: widget.resident,
        savedCount: _savedSites.length,
        notificationsEnabled: _notificationsEnabled,
        onResidentChanged: () => setState(() {}),
        onNotificationsChanged: (value) {
          setState(() => _notificationsEnabled = value);
        },
        onSignOut: widget.onSignOut,
        onDeleteAccount: () {
          setState(() {
            _savedSites.clear();
            _savedListings.clear();
            _inquiries.clear();
            _inquiryDocs.clear();
            _compareIds.clear();
          });
          unawaited(_persistSavedSites());
          widget.onSignOut();
        },
      ),
    ];
    const destinations = <(IconData, IconData, String)>[
      (Icons.map_outlined, Icons.map_rounded, 'Map'),
      (Icons.view_column_outlined, Icons.view_column_rounded, 'Compare'),
      (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Message'),
      (Icons.bookmark_border_rounded, Icons.bookmark_rounded, 'Saved'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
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
              onTap: () => setState(() => _tabIndex = 4),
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
              icon: _withCompareBadge(index, Icon(destinations[index].$1)),
              selectedIcon: _withCompareBadge(
                index,
                Icon(destinations[index].$2),
              ),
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
    required this.hazardScreening,
    required this.sources,
    required this.onToggleHazards,
    required this.onOpenModel,
    required this.onEditProfile,
    required this.compareCount,
    required this.isComparing,
    required this.onToggleCompare,
    required this.isSaved,
    required this.onLayerChanged,
    required this.onSelectCell,
    required this.onBestSite,
    required this.onSaveSite,
    required this.onShowLots,
    this.focusedLot,
    this.categoryFilter,
    this.onClearCategoryFilter,
    this.onSelectCategoryFilter,
  });

  /// Listing pinned on the map (zoomed to its exact location).
  final CommercialLot? focusedLot;

  final CityData city;
  final ScoringResult result;
  final SiteCell selected;
  final Map<String, bool> layers;
  final String? categoryFilter;
  final VoidCallback? onClearCategoryFilter;
  final ValueChanged<String>? onSelectCategoryFilter;
  final double schoolRadius;
  final BusinessProfile profile;

  /// Whether blocks near hazards are screened (and hazards drawn).
  final bool hazardScreening;

  /// Foot-traffic kinds the user chose to count; null means all.
  final Set<TrafficKind>? sources;
  final VoidCallback onToggleHazards;

  /// Opens the scoring and safety settings.
  final VoidCallback onOpenModel;
  final VoidCallback onEditProfile;

  /// Blocks already added to the Compare tab, and whether the selected one is
  /// among them.
  final int compareCount;
  final bool isComparing;
  final VoidCallback onToggleCompare;
  final bool isSaved;
  final ValueChanged<String> onLayerChanged;
  final ValueChanged<String> onSelectCell;
  final VoidCallback onBestSite;

  final VoidCallback onSaveSite;
  final VoidCallback onShowLots;

  @override
  State<_MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<_MapPage> {
  final _transform = TransformationController();
  Size _viewport = Size.zero;
  String? _lastSelected;
  CommercialLot? _centeredLot;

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

  /// Zooms in on a listing's exact location.
  void _centerLot(CommercialLot lot) {
    if (!mounted || _viewport == Size.zero) return;
    const scale = 2.6;
    final mapScale = math
        .min(_viewport.width / 360, _viewport.height / 420)
        .toDouble();
    final mapLeft = (_viewport.width - 360 * mapScale) / 2;
    final mapTop = (_viewport.height - 420 * mapScale) / 2;
    final point = Offset(
      mapLeft + lot.location.dx * mapScale,
      mapTop + lot.location.dy * mapScale,
    );
    final focal = Offset(_viewport.width / 2, _viewport.height / 2 - 30);
    _transform.value = Matrix4.identity()
      ..translate(focal.dx - point.dx * scale, focal.dy - point.dy * scale)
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
    final selected = widget.selected;
    final unsuitable = widget.hazardScreening && selected.isUnsuitable;
    final rating = unsuitable
        ? ('Not suitable', const Color(0xFF6B7A72))
        : _scoreLabel(shownScore);
    bool counts(TrafficKind kind) =>
        widget.profile.trafficWeight(kind) > 0 &&
        (widget.sources?.contains(kind) ?? true);

    Set<TrafficKind>? allowedTrafficKinds(String? category) {
      if (category == null) return null;
      return switch (category) {
        'Transport' => {TrafficKind.terminal},
        'Healthcare' => {TrafficKind.health},
        'Shopping' => {TrafficKind.mall, TrafficKind.market},
        'Grocery' => {TrafficKind.market, TrafficKind.mall},
        'Leisure' => {TrafficKind.park, TrafficKind.mall},
        'Parks' => {TrafficKind.park},
        _ => <TrafficKind>{},
      };
    }

    final catKinds = allowedTrafficKinds(widget.categoryFilter);
    final isCategoryActive = widget.categoryFilter != null;

    final trafficShown = (isCategoryActive
            ? (catKinds != null && catKinds.isNotEmpty)
            : (widget.layers['traffic'] ?? false))
        ? [
            for (final source in widget.city.trafficSources)
              if (isCategoryActive
                  ? catKinds!.contains(source.kind)
                  : counts(source.kind))
                source,
          ]
        : const <TrafficSource>[];

    final effectiveLayers = <String, bool>{
      'heatmap': widget.layers['heatmap'] ?? true,
      'schools': isCategoryActive
          ? widget.categoryFilter == 'Education'
          : (widget.layers['schools'] ?? false),
      'businesses':
          isCategoryActive ? false : (widget.layers['businesses'] ?? false),
      'lots': isCategoryActive
          ? widget.categoryFilter == 'Parking'
          : (widget.layers['lots'] ?? false),
      'traffic': isCategoryActive
          ? (catKinds != null && catKinds.isNotEmpty)
          : (widget.layers['traffic'] ?? false),
    };

    int filteredCount = 0;
    if (widget.categoryFilter == 'Education') {
      filteredCount = widget.city.schools.length;
    } else if (widget.categoryFilter == 'Parking') {
      filteredCount = widget.city.lots
          .where(
            (l) => l.features.any((f) => f.toLowerCase().contains('parking')),
          )
          .length;
    } else if (catKinds != null) {
      filteredCount = trafficShown.length;
    }

    final hazardsShown = widget.hazardScreening
        ? [
            for (final hazard in widget.city.hazards)
              if (widget.profile.hazardRules[hazard.kind]?.isActive ?? false)
                hazard,
          ]
        : const <HazardSite>[];
    final stats = siteStats(
      city: widget.city,
      cell: selected,
      radiusMeters: widget.schoolRadius,
      profile: widget.profile,
      sources: widget.sources,
    );
    final nearbyTotal = stats.sources;
    final nearbyText = kindSummary(stats.kinds, 4);
    final findings = widget.hazardScreening
        ? selected.safety.findings
        : const <HazardFinding>[];
    // Keeps the score legend above the taller sheet.
    final sheetExtra =
        54.0 +
        (nearbyText.isEmpty ? 0.0 : 16.0) +
        (findings.isEmpty ? 0.0 : 36.0 + 15.0 * findings.length);

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final pinned = widget.focusedLot;
        if (pinned != _centeredLot) {
          _centeredLot = pinned;
          if (pinned != null) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _centerLot(pinned),
            );
          }
        }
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
                        focusedLot: widget.focusedLot,
                        layers: effectiveLayers,
                        focusBarangay: widget.result.focusBarangay,
                        isDirectCompetitor: widget.profile.isDirectCompetitor,
                        trafficSources: trafficShown,
                        trafficWeight: widget.profile.trafficWeight,
                        hazards: hazardsShown,
                        hazardRules: widget.profile.hazardRules,
                        screening: widget.hazardScreening,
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
                      label: 'Heatmap',
                      selected: widget.layers['heatmap'] ?? true,
                      markerColor: forest,
                      onTap: () => widget.onLayerChanged('heatmap'),
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Customer infra',
                      selected: widget.layers['traffic']!,
                      markerColor: const Color(0xFFC97A1C),
                      onTap: () {
                        // Schools and other places that bring customers.
                        widget.onLayerChanged('schools');
                        widget.onLayerChanged('traffic');
                      },
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Competitors',
                      selected: widget.layers['businesses']!,
                      markerColor: Colors.white,
                      outlined: true,
                      onTap: () => widget.onLayerChanged('businesses'),
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Available space',
                      selected: widget.layers['lots']!,
                      markerColor: lime,
                      outlined: true,
                      onTap: () => widget.onLayerChanged('lots'),
                    ),
                    const SizedBox(width: 7),
                    _LayerChip(
                      label: 'Hazards',
                      selected: widget.hazardScreening,
                      markerColor: const Color(0xFFB3382C),
                      onTap: widget.onToggleHazards,
                    ),
                  ],
                ),
              ),
            ),
            if (isCategoryActive)
              Positioned(
                top: 102,
                left: 12,
                right: 70,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: forest,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _AreaRatingsCard.icons[widget.categoryFilter] ??
                            Icons.place,
                        size: 15,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${widget.categoryFilter}: $filteredCount establishment${filteredCount == 1 ? '' : 's'}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: widget.onClearCategoryFilter,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.white24,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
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
                  const SizedBox(height: 7),
                  _MapControl(icon: Icons.tune_rounded, onTap: widget.onOpenModel),
                ],
              ),
            ),
            Positioned(
              left: 12,
              bottom: 258 + sheetExtra,
              child: _ScoreLegend(showHazard: widget.hazardScreening),
            ),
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
                                          widget.result.best.id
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
                                  '$nearbyTotal nearby infra · '
                                  '${stats.rivals} competitors · '
                                  '${stats.lots} available space${stats.lots == 1 ? '' : 's'}',
                                  style: const TextStyle(
                                    color: mute,
                                    fontSize: 12,
                                  ),
                                ),
                                if (nearbyText.isNotEmpty)
                                  Text(
                                    'Nearby: $nearbyText',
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
                                    TextSpan(text: unsuitable ? '–' : '$shownScore'),
                                    if (!unsuitable)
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
                      if (findings.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _SafetyNote(assessment: selected.safety),
                      ],
                      const SizedBox(height: 12),
                      for (var index = 0; index < 3; index++)
                        _FactorBar(
                          label: const [
                            'Foot traffic',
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
                          Expanded(
                            child: OutlinedButton(
                              onPressed: widget.onSaveSite,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: forest,
                                side: const BorderSide(color: line),
                              ),
                              child: Text(
                                widget.isSaved ? 'Saved ✓' : 'Save site',
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: widget.onToggleCompare,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: forest,
                                side: const BorderSide(color: line),
                              ),
                              child: Text(
                                widget.isComparing
                                    ? 'In comparison ✓'
                                    : 'Compare this site',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: widget.onShowLots,
                          style: FilledButton.styleFrom(
                            backgroundColor: forest,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text(
                            'Available space',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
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
    required this.trafficSources,
    required this.trafficWeight,
    required this.hazards,
    required this.hazardRules,
    required this.screening,
    this.focusBarangay,
    this.focusedLot,
    this.alternativeIds = const {},
  });

  /// Listing whose exact location is marked with a large pin.
  final CommercialLot? focusedLot;

  /// Foot-traffic sources to draw (already filtered for the business).
  final List<TrafficSource> trafficSources;
  final double Function(TrafficKind kind) trafficWeight;

  /// Hazards to draw with their safe-distance rings.
  final List<HazardSite> hazards;
  final HazardRules hazardRules;

  /// Whether blocks ruled out by hazards are drawn hatched.
  final bool screening;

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
    if (layers['heatmap'] ?? true) {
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
        if (screening && cell.isUnsuitable) {
          _paintHatched(canvas, cellRect);
          continue;
        }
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
    }
    for (final hazard in hazards) {
      final color = Color(hazard.kind.colorValue);
      final reach =
          (hazardRules[hazard.kind]?.reachMeters ?? 0) /
          metersPerCell *
          gridCellSize;
      canvas.drawCircle(
        hazard.location,
        reach,
        Paint()..color = color.withValues(alpha: 0.10),
      );
      canvas.drawCircle(
        hazard.location,
        reach,
        Paint()
          ..color = color.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7,
      );
    }
    for (final source in trafficSources) {
      final color = Color(source.kind.colorValue);
      final alpha = 0.55 + 0.45 * trafficWeight(source.kind);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: source.location, width: 9, height: 9),
        const Radius.circular(2.2),
      );
      canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: alpha));
      canvas.drawRRect(
        rect,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      _paintGlyph(canvas, source.kind.glyph, source.location, 5.6);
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
    for (final hazard in hazards) {
      final c = hazard.location;
      final triangle = Path()
        ..moveTo(c.dx, c.dy - 5.5)
        ..lineTo(c.dx + 5.5, c.dy + 4)
        ..lineTo(c.dx - 5.5, c.dy + 4)
        ..close();
      canvas.drawPath(triangle, Paint()..color = Color(hazard.kind.colorValue));
      canvas.drawPath(
        triangle,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..strokeJoin = StrokeJoin.round,
      );
      _paintGlyph(canvas, '!', Offset(c.dx, c.dy + 0.6), 5.6);
    }
    canvas.restore();

    final pinned = focusedLot;
    if (pinned != null) {
      final c = pinned.location;
      const pinColor = Color(0xFFD7263D);
      canvas.drawCircle(c, 11, Paint()..color = pinColor.withValues(alpha: 0.18));
      canvas.drawCircle(c, 2.2, Paint()..color = pinColor);
      final head = Offset(c.dx, c.dy - 13);
      final pin = Path()
        ..moveTo(c.dx, c.dy)
        ..cubicTo(c.dx - 2, c.dy - 5, c.dx - 7, c.dy - 8, c.dx - 7, c.dy - 13)
        ..arcToPoint(
          Offset(c.dx + 7, c.dy - 13),
          radius: const Radius.circular(7),
        )
        ..cubicTo(c.dx + 7, c.dy - 8, c.dx + 2, c.dy - 5, c.dx, c.dy)
        ..close();
      canvas.drawPath(pin, Paint()..color = pinColor);
      canvas.drawPath(
        pin,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(head, 2.6, Paint()..color = Colors.white);
    }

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

  /// Grey diagonal hatching marks a block that is too close to a hazard.
  void _paintHatched(Canvas canvas, RRect rect) {
    canvas.save();
    canvas.clipRRect(rect);
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFD3DAD5));
    final stripe = Paint()
      ..color = const Color(0xFF7D8A83)
      ..strokeWidth = 1.1;
    final box = rect.outerRect;
    for (var d = -box.height; d < box.width; d += 3.6) {
      canvas.drawLine(
        Offset(box.left + d, box.bottom),
        Offset(box.left + d + box.height, box.top),
        stripe,
      );
    }
    canvas.restore();
  }

  void _paintGlyph(Canvas canvas, String glyph, Offset center, double size) {
    final text = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          color: Colors.white,
          fontSize: size,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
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
                      profile.offerLabel,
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
                  shape: label == 'Available space'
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
  const _ScoreLegend({this.showHazard = false});

  final bool showHazard;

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
          if (showHazard)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD3DAD5),
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: const Color(0xFF7D8A83)),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      'Too close to hazard',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(fontSize: 9, color: mute),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Explains why a block is ruled out or flagged, with the distances.
class _SafetyNote extends StatelessWidget {
  const _SafetyNote({required this.assessment});

  final SafetyAssessment assessment;

  @override
  Widget build(BuildContext context) {
    final bad = assessment.isUnsuitable;
    final color = bad ? const Color(0xFFB3382C) : const Color(0xFF8A6A12);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: bad ? const Color(0xFFFBE9E7) : const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bad ? 'Not recommended' : 'Caution',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          for (final reason in assessment.reasons)
            Text(reason, style: const TextStyle(fontSize: 11.5, color: ink)),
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

String _capitalizeFirst(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

String _hazardRuleText(HazardBuffer buffer) => buffer.unsuitableWithin > 0
    ? 'Not suitable within ${buffer.unsuitableWithin} m. '
          'Caution up to ${buffer.cautionWithin} m'
    : 'Caution within ${buffer.cautionWithin} m';

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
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

class _ModelPage extends StatelessWidget {
  const _ModelPage({
    required this.profile,
    required this.result,
    required this.useEntropy,
    required this.customWeights,
    required this.schoolRadius,
    required this.hazardScreening,
    required this.sources,
    required this.onHazardScreeningChanged,
    required this.onSourceToggled,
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
  final bool hazardScreening;
  final Set<TrafficKind>? sources;
  final ValueChanged<bool> onHazardScreeningChanged;
  final ValueChanged<TrafficKind> onSourceToggled;
  final int openExplanation;
  final ValueChanged<bool> onModeChanged;
  final void Function(int, double) onWeightChanged;
  final ValueChanged<double> onRadiusChanged;
  final ValueChanged<int> onExplanationChanged;

  @override
  Widget build(BuildContext context) {
    const names = [
      'Foot traffic',
      'Competition density',
      'Lot availability',
    ];
    const explanations = [
      (
        'Grid the city',
        'Valenzuela is split into blocks about 500 m wide. Each block counts nearby foot-traffic sources (schools, markets, factories, churches, terminals and more), competing stores and open lots.',
      ),
      (
        'Weigh the factors',
        'Shannon entropy measures how much each factor tells blocks apart, then turns that into weights.',
      ),
      (
        'Rank with TOPSIS',
        'Each block is compared with an ideal site (near places that bring customers, few rivals, many lots) and a worst one. Closer to ideal means a higher score.',
      ),
      (
        'Screen for safety',
        'Blocks too close to a dumpsite, sewage plant, chemical plant or flood-prone area are hatched on the map and never picked as the best site or in Top 3 picks. Blocks a little further away get a caution and a lower score. The safe distance depends on the business.',
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        const _PageHeading(
          title: 'How scores work',
          subtitle: 'Every block is scored on three factors, then checked for hazards. Choose how much each factor matters.',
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
              _ProfileFact(label: 'Business', value: profile.type.label),
              _ProfileFact(
                label: 'Items sold',
                value: profile.products.isEmpty
                    ? 'None chosen'
                    : profile.products.join(', '),
              ),
              _ProfileFact(
                label: 'Competitors counted',
                value: profile.competitorSummary,
              ),
              _ProfileFact(
                label: 'Student demand',
                value:
                    '${profile.studentDemandLabel} (schools count at ${(profile.schoolSourceWeight * 100).round()}%)',
              ),
              _ProfileFact(
                label: 'Foot traffic from',
                value: profile.trafficSummary,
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
                    ? '${profile.barangay}: its best block scores 100. Other areas are dimmer on the map, but still scored'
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
          title: 'Foot-traffic sources',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  for (final kind in profile.trafficKinds)
                    FilterChip(
                      avatar: CircleAvatar(
                        backgroundColor: Color(kind.colorValue),
                        child: Text(
                          kind.glyph,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      label: Text(
                        '${_capitalizeFirst(kind.plural)} '
                        '${(profile.trafficWeight(kind) * 100).round()}%',
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: sources?.contains(kind) ?? true,
                      onSelected: (_) => onSourceToggled(kind),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose which places bring customers to this business. The percentage is how strongly each one counts. Changing this updates the map and scores.',
                style: TextStyle(color: mute, fontSize: 12, height: 1.45),
              ),
            ],
          ),
        ),
        _InfoCard(
          title: 'Hazard screening',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Hide blocks near places that are unsafe or unclean for this business.',
                      style: TextStyle(color: mute, fontSize: 12.5, height: 1.4),
                    ),
                  ),
                  Switch(
                    value: hazardScreening,
                    activeThumbColor: forest,
                    onChanged: onHazardScreeningChanged,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final kind in profile.hazardKinds)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: 3, right: 9),
                        decoration: BoxDecoration(
                          color: Color(kind.colorValue),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: kind.label,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text:
                                    '\n${_hazardRuleText(profile.hazardRules[kind]!)}',
                                style: const TextStyle(color: mute),
                              ),
                            ],
                          ),
                          style: const TextStyle(fontSize: 12.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              if (hazardScreening)
                Text(
                  '${result.unsuitableCount} of ${result.cells.length} blocks are ruled out for this business.',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 8),
              const Text(
                'Needs verification. DOH rules do not allow groceries and sari-sari stores within 25 m of dumpsites, cesspools, lagoons, chemical or manufacturing plants and sewage plants. The longer distances and the hazard locations shown here are samples. They still need to be checked with city zoning, the health office and flood maps.',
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
                  'How far from a school, market or other foot-traffic source a block still counts as nearby.',
                  style: TextStyle(color: mute, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        _InfoCard(
          title: 'How to use',
          child: Column(
            children: [
              for (final step in const <(String, String)>[
        ('Choose your business', 'Tap the bar at the top of the map. Pick your business, the items you sell and, if you like, a preferred barangay.'),
        ('Read the map', 'Red means a higher score and blue means a lower score. Tap any block to see its score, nearby infrastructure, competitors and available space.'),
        ('Check safety', 'Tap Hazards on the map to hide or show blocks that are too close to hazards. A block with a caution note is allowed, but look at it closely first.'),
        ('Compare sites', 'Tap Compare on a block. Add up to 3, then open the Compare tab to see them side by side.'),
        ('Find a space', 'Tap Available space on a block to see listings nearby with their price, owner, contact and picture. Save a listing or send an inquiry.'),
        ('Save and follow up', 'Tap Save on blocks and listings you like and find them in the Saved tab. Inquiries and space details are in the Message tab.'),
        ('Adjust the scoring', 'Tap the sliders button on the map to change how factors are weighed, which places count as customer infrastructure and the hazard safety distances.'),
              ])
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  shape: const Border(),
                  collapsedShape: const Border(),
                  title: Text(
                    step.$1,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        step.$2,
                        style: const TextStyle(
                          color: mute,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const _InfoCard(
          title: 'Map data',
          child: Text(
            'Barangay outlines represent Valenzuela City. Schools, other foot-traffic sources, hazards, competing stores and available spaces are sample points for this prototype and should be replaced with verified city records. Hazards from the website\'s infrastructure data replace the samples of the same kind when available.',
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

/// Up to three blocks side by side, with the best value in each row
/// highlighted and a short plain-language summary.
class _ComparePage extends StatelessWidget {
  const _ComparePage({
    required this.city,
    required this.result,
    required this.profile,
    required this.hazardScreening,
    required this.sources,
    required this.schoolRadius,
    required this.ids,
    required this.onRemove,
    required this.onTopPicks,
    required this.onSavedSites,
    required this.onShowOnMap,
    required this.onSaveAnalysis,
    required this.onAddLocation,
  });

  final CityData city;
  final ScoringResult result;
  final BusinessProfile profile;
  final bool hazardScreening;
  final Set<TrafficKind>? sources;
  final double schoolRadius;
  final List<String> ids;
  final ValueChanged<String> onRemove;
  final VoidCallback onTopPicks;
  final VoidCallback onSavedSites;
  final ValueChanged<String> onShowOnMap;

  /// Saves every compared block to Saved sites.
  final VoidCallback onSaveAnalysis;

  /// Goes back to the map to pick another block to compare.
  final VoidCallback onAddLocation;

  static const _letters = ['A', 'B', 'C'];
  static const _ruledOut = Color(0xFF6B7A72);

  Color _badgeColor(SiteCell cell) =>
      cell.isUnsuitable ? _ruledOut : heatColor(cell.heat);

  Widget _badge(String letter, Color color, {Color textColor = Colors.white}) =>
      Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          letter,
          style: TextStyle(
            color: textColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      );

  /// A block's letter, name and big score. The best block is outlined.
  Widget _scoreCard(int index, SiteCell cell, {required bool best}) {
    final bad = cell.isUnsuitable;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(left: index == 0 ? 0 : 10),
        child: Material(
          color: Colors.white,
          shape: shape.copyWith(
            side: BorderSide(color: best ? forest : line, width: best ? 1.6 : 1),
          ),
          child: InkWell(
            customBorder: shape,
            onTap: () => onShowOnMap(cell.id),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: best ? forest : mist,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _letters[index],
                          style: TextStyle(
                            color: best ? Colors.white : forest,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        onTap: () => onRemove(cell.id),
                        borderRadius: BorderRadius.circular(12),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: mute,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cell.zone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: bad ? '–' : '${cell.score}',
                          style: const TextStyle(
                            fontSize: 34,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (!bad)
                          const TextSpan(
                            text: ' / 100',
                            style: TextStyle(color: mute, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  if (bad)
                    const Text(
                      'Not suitable',
                      style: TextStyle(
                        color: Color(0xFFB3382C),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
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

  Widget _barRow(String letter, double value, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 16,
          child: Text(
            letter,
            style: const TextStyle(
              color: mute,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 9,
              color: const Color(0xFFE6EEE8),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (value / 100).clamp(0.0, 1.0),
                child: Container(color: color),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  /// One bar per block for each of the three scoring factors. The strongest
  /// block in a factor gets the dark bar; longer is always better.
  Widget _factorBars(List<SiteCell> cells, List<CompareRow> rows) {
    const factors = [
      ('Foot traffic', 'Foot traffic'),
      ('Low competition', 'Low competition'),
      ('Lot availability', 'Space availability'),
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (rowLabel, title) in factors) ...[
            Text(
              title,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            () {
              final row = rows.firstWhere((r) => r.label == rowLabel);
              final wins = row.winners;
              final anyWinner = wins.any((w) => w);
              return Column(
                children: [
                  for (var i = 0; i < cells.length; i++)
                    _barRow(
                      _letters[i],
                      row.scores![i],
                      cells[i].isUnsuitable
                          ? const Color(0xFFB7C0BA)
                          : (!anyWinner || wins[i])
                          ? const Color(0xFF1E7F55)
                          : const Color(0xFF8CC3A3),
                    ),
                ],
              );
            }(),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _headerCell(int index, SiteCell cell) => Expanded(
    child: Container(
      color: paper,
      padding: const EdgeInsets.fromLTRB(7, 12, 7, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _badge(_letters[index], _badgeColor(cell)),
          const SizedBox(height: 3),
          Text(
            cell.zone,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Block ${cell.blockName}',
            style: const TextStyle(color: mute, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              InkWell(
                onTap: () => onShowOnMap(cell.id),
                child: const Text(
                  'Map',
                  style: TextStyle(
                    color: moss,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              InkWell(
                onTap: () => onRemove(cell.id),
                child: const Text(
                  'Remove',
                  style: TextStyle(color: mute, fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _table(List<SiteCell> cells, List<CompareRow> rows) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(width: 76, child: ColoredBox(color: paper)),
                for (var i = 0; i < cells.length; i++)
                  _headerCell(i, cells[i]),
              ],
            ),
          ),
          for (final row in rows)
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: line)),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 76,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 9,
                      ),
                      child: Text(
                        row.label,
                        style: const TextStyle(color: mute, fontSize: 11.5),
                      ),
                    ),
                    for (var i = 0; i < cells.length; i++)
                      Expanded(
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 9,
                          ),
                          color: row.winners[i]
                              ? const Color(0xFFEAF4D8)
                              : null,
                          child: Text(
                            row.values[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: row.winners[i] ? forest : ink,
                              fontSize: row.compact ? 11 : 12.5,
                              height: row.compact ? 1.35 : null,
                              fontWeight: row.compact
                                  ? FontWeight.w500
                                  : FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cells = [
      for (final id in ids) result.cell(id),
    ].whereType<SiteCell>().toList();
    final count = cells.length;
    final stats = [
      for (final cell in cells)
        siteStats(
          city: city,
          cell: cell,
          radiusMeters: schoolRadius,
          profile: profile,
          sources: sources,
        ),
    ];
    final rows = count < 2
        ? const <CompareRow>[]
        : compareRows(
            cells: cells,
            stats: stats,
            screening: hazardScreening,
            verdictOf: (score) => _scoreLabel(score).$1,
          );
    final summary = count < 2
        ? const <String>[]
        : compareSummary(cells, screening: hazardScreening);
    final eligible = cells.where((c) => !c.isUnsuitable).toList();
    final bestCell = count >= 2 && eligible.isNotEmpty
        ? eligible.reduce((a, b) => b.score > a.score ? b : a)
        : null;
    final flagged = [
      for (var i = 0; i < cells.length; i++)
        if (hazardScreening && cells[i].safety.findings.isNotEmpty) i,
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
            children: [
              _PageHeading(title: 'Compare', subtitle: profile.summary),
              if (count == 0) ...[
                const _EmptyState(
                  title: 'Nothing to compare yet',
                  message:
                      'Tap a block on the map and choose Compare this site, or start with the shortcuts below.',
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onTopPicks,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: forest,
                          side: const BorderSide(color: line),
                        ),
                        child: const Text('Top 3 picks'),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSavedSites,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: forest,
                          side: const BorderSide(color: line),
                        ),
                        child: const Text('Saved sites'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < count; i++)
                      _scoreCard(
                        i,
                        cells[i],
                        best: identical(cells[i], bestCell),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (count < 2)
                  const _EmptyState(
                    title: 'Add one more location',
                    message:
                        'Tap Add location, pick another block on the map, then choose Compare this site.',
                  )
                else ...[
                  _factorBars(cells, rows),
                  for (final i in flagged) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${_letters[i]} · ${cells[i].zone}',
                      style: const TextStyle(color: mute, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    _SafetyNote(assessment: cells[i].safety),
                  ],
                  const SizedBox(height: 14),
                  _InfoCard(
                    title: 'Decision recommendation',
                    child: Text(
                      summary.first,
                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                    ),
                  ),
                  Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: const Text(
                        'See full comparison',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: forest,
                        ),
                      ),
                      children: [
                        _table(cells, rows),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(2, 8, 2, 8),
                          child: Text(
                            'Green means the best in that row.',
                            style: TextStyle(color: mute, fontSize: 11.5),
                          ),
                        ),
                        for (final sentence in summary.skip(1))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              sentence,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
          child: Row(
            children: [
              Expanded(
                flex: 11,
                child: FilledButton(
                  onPressed: count == 0 ? null : onSaveAnalysis,
                  style: FilledButton.styleFrom(
                    backgroundColor: forest,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Save analysis',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 10,
                child: OutlinedButton.icon(
                  onPressed: onAddLocation,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'Add location',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: forest,
                    side: const BorderSide(color: line),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _inquiryStatusTag(bool sent) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  decoration: BoxDecoration(
    color: sent ? mist : const Color(0xFFF1ECE0),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text(
    sent ? 'Sent' : 'Unsent',
    style: TextStyle(
      color: sent ? moss : const Color(0xFF7A5A0C),
      fontSize: 11,
      fontWeight: FontWeight.w600,
    ),
  ),
);

/// Message tab: the inquiries sent to space owners, and the details of each
/// space asked about (research walkthrough: Message > Inquiries, Info of
/// available space).
class _MessagePage extends StatefulWidget {
  const _MessagePage({
    required this.city,
    required this.inquiries,
    required this.savedListings,
    required this.onToggleListing,
    required this.onSetInquiry,
    required this.onDeleteInquiry,
    required this.onOpenChat,
    required this.onShowOnMap,
    this.onSelectCategoryFilter,
  });

  final ValueChanged<int> onShowOnMap;
  final ValueChanged<int> onOpenChat;
  final ValueChanged<String>? onSelectCategoryFilter;
  final CityData city;

  /// Listing index to whether the inquiry is sent (false means unsent).
  final Map<int, bool> inquiries;
  final Set<int> savedListings;
  final ValueChanged<int> onToggleListing;
  final void Function(int index, bool sent) onSetInquiry;
  final ValueChanged<int> onDeleteInquiry;

  @override
  State<_MessagePage> createState() => _MessagePageState();
}

class _MessagePageState extends State<_MessagePage> {
  int _tab = 0;

  Widget _button(String label, VoidCallback onTap, {bool filled = false}) =>
      filled
      ? FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(backgroundColor: forest),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        )
      : OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: forest,
            side: const BorderSide(color: line),
          ),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        );

  Widget _inquiryCard(int index) {
    final lot = widget.city.lots[index];
    final sent = widget.inquiries[index] == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lot.type,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${lot.barangay} · To ${lot.owner}',
                        style: const TextStyle(color: mute, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _inquiryStatusTag(sent),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: paper,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Hello, I am interested in your ${lot.type.toLowerCase()} in '
                '${lot.barangay} (${lot.areaSqm} sqm, ₱${_formatAmount(lot.rentPerMonth)}/mo). '
                'Is it still available?',
                style: const TextStyle(fontSize: 12.5, height: 1.45),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              sent
                  ? 'Sent to ${lot.owner}. Their replies appear in the chat.'
                  : 'You unsent this inquiry.',
              style: const TextStyle(color: mute, fontSize: 12),
            ),
            const SizedBox(height: 10),
            if (sent) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => widget.onOpenChat(index),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Open chat'),
                  style: FilledButton.styleFrom(backgroundColor: forest),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: _button(
                    'Delete',
                    () => widget.onDeleteInquiry(index),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: sent
                      ? _button(
                          'Unsend',
                          () => widget.onSetInquiry(index, false),
                        )
                      : _button(
                          'Send again',
                          () => widget.onSetInquiry(index, true),
                          filled: true,
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _spaceCard(int index) {
    final lot = widget.city.lots[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PhotoGallery(lot: lot, height: 150, rounded: false),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _listingTitle(lot),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '₱${_formatAmount(lot.rentPerMonth)}/mo',
                      style: const TextStyle(
                        color: forest,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ProfileFact(label: 'Address', value: _listingAddress(lot)),
                _ProfileFact(label: 'Size', value: '${lot.areaSqm} sqm'),
                _ProfileFact(label: 'Owner', value: lot.owner),
                _ProfileFact(
                  label: 'Email',
                  value: lot.email.isEmpty ? 'Not provided' : lot.email,
                ),
                _ProfileFact(
                  label: 'Contact',
                  value: lot.contact.isEmpty ? 'Not provided' : lot.contact,
                ),
                if (lot.features.isNotEmpty)
                  _ProfileFact(label: 'Features', value: lot.feature),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => widget.onShowOnMap(index),
                    icon: const Icon(Icons.place, size: 18),
                    label: const Text('Show on map'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD7263D),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _openListingDetails(
                      context,
                      city: widget.city,
                      lot: lot,
                      index: index,
                      savedListings: widget.savedListings,
                      inquiries: widget.inquiries,
                      onToggleSave: widget.onToggleListing,
                      onSetInquiry: widget.onSetInquiry,
                      onSelectCategory: widget.onSelectCategoryFilter,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: forest,
                      side: const BorderSide(color: line),
                    ),
                    child: const Text('View all details'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lotCount = widget.city.lots.length;
    final indexes = widget.inquiries.keys
        .where((i) => i >= 0 && i < lotCount)
        .toList()
      ..sort();
    final sentCount = indexes.where((i) => widget.inquiries[i] == true).length;
    final List<Widget> body;
    if (indexes.isEmpty) {
      body = const [
        _EmptyState(
          title: 'No messages yet',
          message:
              'Open Available space on a block and send an inquiry to the owner.',
        ),
      ];
    } else if (_tab == 0) {
      body = [for (final index in indexes) _inquiryCard(index)];
    } else {
      body = [for (final index in indexes) _spaceCard(index)];
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        const _PageHeading(
          title: 'Message',
          subtitle:
              'Inquiries you sent to space owners, and the details of each space.',
        ),
        _SegmentSelector(
          labels: [
            sentCount > 0 ? 'Inquiries · $sentCount' : 'Inquiries',
            'Space info',
          ],
          selectedIndex: _tab,
          onSelected: (index) => setState(() => _tab = index),
        ),
        const SizedBox(height: 14),
        ...body,
      ],
    );
  }
}

/// "Storefront for lease".
String _listingTitle(CommercialLot lot) =>
    lot.type == 'Storefront' ? 'Storefront for lease' : '${lot.type} for lease';

/// The exact address, or the barangay when the listing has none.
String _listingAddress(CommercialLot lot) => lot.address.isNotEmpty
    ? lot.address
    : '${lot.barangay}, Valenzuela City';

/// Pictures of a space. Swipe through them; a drawn storefront stands in when
/// a listing has none or a picture cannot be loaded.
class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery({
    required this.lot,
    this.height = 150,
    this.rounded = true,
  });

  final CommercialLot lot;
  final double height;
  final bool rounded;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

const _sampleStorefrontPhotos = [
  'assets/listings/storefront_1.jpg',
  'assets/listings/storefront_2.jpg',
  'assets/listings/storefront_3.jpg',
];

String _sampleListingPhoto(CommercialLot lot) => _sampleStorefrontPhotos[
  lot.id.hashCode.abs() % _sampleStorefrontPhotos.length
];

class _PhotoGalleryState extends State<_PhotoGallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget get _placeholder => CustomPaint(
    painter: _StorefrontPainter(widget.lot.id.hashCode.abs()),
    size: Size.infinite,
  );

  Widget _image(String path) {
    Widget fallback(BuildContext context, Object error, StackTrace? stack) =>
        _placeholder;
    return path.startsWith('http')
        ? Image.network(
            path,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: fallback,
          )
        : Image.asset(
            path,
            fit: BoxFit.cover,
            width: double.infinity,
            errorBuilder: fallback,
          );
  }

  @override
  Widget build(BuildContext context) {
    // Every listing shows one of the sample storefront photos.
    final photos = [_sampleListingPhoto(widget.lot)];
    final Widget content;
    if (photos.isEmpty) {
      content = _placeholder;
    } else if (photos.length == 1) {
      content = _image(photos.first);
    } else {
      content = Stack(
        fit: StackFit.expand,
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (page) => setState(() => _page = page),
            children: [for (final photo in photos) _image(photo)],
          ),
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${_page + 1}/${photos.length}',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < photos.length; i++)
                  Container(
                    width: i == _page ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == _page ? Colors.white : Colors.white60,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    final box = SizedBox(
      height: widget.height,
      width: double.infinity,
      child: content,
    );
    return widget.rounded
        ? ClipRRect(borderRadius: BorderRadius.circular(12), child: box)
        : box;
  }
}

/// Round bookmark button laid over a listing's picture.
class _SaveBubble extends StatelessWidget {
  const _SaveBubble({required this.saved, required this.onTap});

  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            size: 20,
            color: forest,
          ),
        ),
      ),
    );
  }
}

/// Opens the full details of a listing.
Future<void> _openListingDetails(
  BuildContext context, {
  required CityData city,
  required CommercialLot lot,
  required int index,
  required Set<int> savedListings,
  required Map<int, bool> inquiries,
  required ValueChanged<int> onToggleSave,
  required void Function(int index, bool sent) onSetInquiry,
  ValueChanged<String>? onSelectCategory,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => _ListingDetailsPage(
        city: city,
        lot: lot,
        index: index,
        savedListings: savedListings,
        inquiries: inquiries,
        onToggleSave: onToggleSave,
        onSetInquiry: onSetInquiry,
        onSelectCategory: onSelectCategory,
      ),
    ),
  );
}

IconData _socialIcon(String platform) => switch (platform.toLowerCase()) {
  'facebook' => Icons.facebook,
  'instagram' => Icons.camera_alt_outlined,
  'tiktok' => Icons.music_note_rounded,
  _ => Icons.public,
};

/// Everything about one storefront for lease: pictures, exact address,
/// description, features, lease details and how to reach the owner.
class _ListingDetailsPage extends StatefulWidget {
  const _ListingDetailsPage({
    required this.city,
    required this.lot,
    required this.index,
    required this.savedListings,
    required this.inquiries,
    required this.onToggleSave,
    required this.onSetInquiry,
    this.onSelectCategory,
  });

  final CityData city;
  final CommercialLot lot;
  final int index;
  final Set<int> savedListings;
  final Map<int, bool> inquiries;
  final ValueChanged<int> onToggleSave;
  final void Function(int index, bool sent) onSetInquiry;
  final ValueChanged<String>? onSelectCategory;

  @override
  State<_ListingDetailsPage> createState() => _ListingDetailsPageState();
}

class _ListingDetailsPageState extends State<_ListingDetailsPage> {
  late final AreaInfo _area = AreaInfo.forLot(widget.city, widget.lot);
  bool _showAllNearby = false;

  Future<void> _copy(String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _showMessage(context, '$label copied.');
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
    ),
  );

  Widget _contactRow(IconData icon, String label, String value) => InkWell(
    onTap: () => _copy(label, value),
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 21, color: forest),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: mute, fontSize: 11.5)),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.copy_rounded, size: 16, color: mute),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final lot = widget.lot;
    final saved = widget.savedListings.contains(widget.index);
    final sent = widget.inquiries[widget.index] == true;
    final hasContact =
        lot.email.isNotEmpty || lot.contact.isNotEmpty || lot.socials.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
        ),
        title: const Text('Listing details'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _PhotoGallery(lot: lot, height: 260, rounded: false),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              _listingTitle(lot),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '₱${_formatAmount(lot.rentPerMonth)}/mo',
                            style: const TextStyle(
                              color: forest,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Exact address',
                        style: TextStyle(color: mute, fontSize: 11.5),
                      ),
                      const SizedBox(height: 3),
                      InkWell(
                        onTap: () => _copy('Address', _listingAddress(lot)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 1),
                              child: Icon(
                                Icons.place_outlined,
                                size: 19,
                                color: forest,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _listingAddress(lot),
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (lot.address.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Text(
                            'The owner has not given a street address yet. Send an inquiry to ask.',
                            style: TextStyle(color: mute, fontSize: 12),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _ListingTag('${lot.areaSqm} sqm'),
                          if (lot.details['Availability'] != null)
                            _ListingTag(lot.details['Availability']!),
                          if (lot.details['Lease term'] != null)
                            _ListingTag(lot.details['Lease term']!),
                        ],
                      ),
                      if (lot.description.isNotEmpty) ...[
                        _heading('About this space'),
                        Text(
                          lot.description,
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                      ],
                      if (lot.features.isNotEmpty) ...[
                        _heading('Features'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final feature in lot.features)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                    color: moss,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    feature,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                              ),
                          ],
                        ),
                      ],
                      _heading('Lease details'),
                      _ProfileFact(
                        label: 'Monthly rent',
                        value: '₱${_formatAmount(lot.rentPerMonth)}',
                      ),
                      _ProfileFact(
                        label: 'Floor area',
                        value: '${lot.areaSqm} sqm',
                      ),
                      for (final entry in lot.details.entries)
                        _ProfileFact(label: entry.key, value: entry.value),
                      _heading('Discover the area'),
                      _AreaRatingsCard(
                        area: _area,
                        onSelectCategory: (category) {
                          Navigator.of(context).pop();
                          widget.onSelectCategory?.call(category);
                        },
                      ),
                      _heading("What's nearby"),
                      _NearbyList(
                        places: _area.nearby,
                        expanded: _showAllNearby,
                        onToggle: () =>
                            setState(() => _showAllNearby = !_showAllNearby),
                      ),
                      _heading('Owner'),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    radius: 18,
                                    backgroundColor: mist,
                                    child: Icon(
                                      Icons.person_rounded,
                                      color: forest,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          lot.owner,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const Text(
                                          'Owner of this space',
                                          style: TextStyle(
                                            color: mute,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (lot.email.isNotEmpty)
                                _contactRow(
                                  Icons.mail_outline_rounded,
                                  'Email',
                                  lot.email,
                                ),
                              if (lot.contact.isNotEmpty)
                                _contactRow(
                                  Icons.phone_outlined,
                                  'Contact number',
                                  lot.contact,
                                ),
                              for (final entry in lot.socials.entries)
                                _contactRow(
                                  _socialIcon(entry.key),
                                  entry.key,
                                  entry.value,
                                ),
                              if (!hasContact)
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'No contact details yet. Send an inquiry to reach the owner.',
                                    style: TextStyle(color: mute, fontSize: 12.5),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap an address, email, number or social media to copy it.',
                        style: TextStyle(color: mute, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        widget.onToggleSave(widget.index);
                        setState(() {});
                      },
                      icon: Icon(
                        saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 20,
                      ),
                      label: Text(saved ? 'Saved' : 'Save'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: forest,
                        side: const BorderSide(color: line),
                        minimumSize: const Size.fromHeight(50),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: sent
                        ? OutlinedButton(
                            onPressed: () {
                              widget.onSetInquiry(widget.index, false);
                              setState(() {});
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: forest,
                              side: const BorderSide(color: line),
                              minimumSize: const Size.fromHeight(50),
                            ),
                            child: const Text('Inquiry sent · Unsend'),
                          )
                        : FilledButton(
                            onPressed: () {
                              widget.onSetInquiry(widget.index, true);
                              setState(() {});
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: forest,
                              minimumSize: const Size.fromHeight(50),
                            ),
                            child: const Text('Send inquiry'),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StorefrontPainter extends CustomPainter {
  const _StorefrontPainter(this.seed);

  final int seed;

  static const _walls = [
    Color(0xFFE9D7B8),
    Color(0xFFCFE0D2),
    Color(0xFFD9D2E9),
    Color(0xFFE8C9C0),
    Color(0xFFC9DDE8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDCEBF2),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.82, w, h * 0.18),
      Paint()..color = const Color(0xFFB9C2B5),
    );
    final wall = Rect.fromLTWH(w * 0.16, h * 0.16, w * 0.68, h * 0.66);
    canvas.drawRect(wall, Paint()..color = _walls[seed % _walls.length]);
    // Striped awning.
    final awning = Rect.fromLTWH(
      wall.left - 6,
      wall.top + wall.height * 0.26,
      wall.width + 12,
      wall.height * 0.17,
    );
    const stripes = 10;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          awning.left + awning.width / stripes * i,
          awning.top,
          awning.width / stripes,
          awning.height,
        ),
        Paint()..color = i.isEven ? forest : Colors.white,
      );
    }
    // Door and window.
    canvas.drawRect(
      Rect.fromLTWH(
        wall.left + wall.width * 0.1,
        wall.top + wall.height * 0.5,
        wall.width * 0.26,
        wall.height * 0.5,
      ),
      Paint()..color = const Color(0xFF6B4F2A),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        wall.left + wall.width * 0.46,
        wall.top + wall.height * 0.52,
        wall.width * 0.44,
        wall.height * 0.3,
      ),
      Paint()..color = const Color(0xFFBFD9E6),
    );
    // Sign board.
    canvas.drawRect(
      Rect.fromLTWH(
        wall.left + wall.width * 0.25,
        wall.top + wall.height * 0.06,
        wall.width * 0.5,
        wall.height * 0.14,
      ),
      Paint()..color = lime,
    );
  }

  @override
  bool shouldRepaint(_StorefrontPainter oldDelegate) => oldDelegate.seed != seed;
}

/// Saved listings and saved sites, in two tabs as in the research walkthrough
/// (Saved > Saved listings, Saved sites).
class _SavedPage extends StatefulWidget {
  const _SavedPage({
    required this.city,
    required this.result,
    required this.savedSites,
    required this.savedListings,
    required this.inquiries,
    required this.onSelect,
    required this.onRemove,
    required this.onRate,
    required this.onRemoveListing,
    required this.onSetInquiry,
    required this.onShowOnMap,
    this.onSelectCategoryFilter,
  });

  final ValueChanged<int> onShowOnMap;
  final ValueChanged<String>? onSelectCategoryFilter;
  final CityData city;
  final ScoringResult result;
  final Map<String, int> savedSites;
  final Set<int> savedListings;

  /// Listing index to whether the inquiry is sent (false means unsent).
  final Map<int, bool> inquiries;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onRemove;
  final void Function(String, int) onRate;
  final ValueChanged<int> onRemoveListing;
  final void Function(int index, bool sent) onSetInquiry;

  @override
  State<_SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<_SavedPage> {
  int _tab = 0;

  String _count(String label, int n) => n > 0 ? '$label · $n' : label;

  Widget _siteCard(SiteCell cell) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            InkWell(
              onTap: () => widget.onSelect(cell.id),
              borderRadius: BorderRadius.circular(13),
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cell.isUnsuitable
                      ? const Color(0xFF6B7A72)
                      : heatColor(cell.heat),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  cell.isUnsuitable ? '–' : '${cell.score}',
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
                          onPressed: () => widget.onRate(cell.id, star),
                          icon: Icon(
                            Icons.star_rounded,
                            size: 20,
                            color: (widget.savedSites[cell.id] ?? 0) >= star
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
              onPressed: () => widget.onRemove(cell.id),
              icon: const Icon(Icons.delete_outline_rounded, color: mute),
            ),
          ],
        ),
      ),
    );
  }

  /// A listing with its price, and [actions] underneath.
  Widget _listingCard(
    int index, {
    String? note,
    required List<Widget> actions,
  }) {
    final lot = widget.city.lots[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PhotoGallery(lot: lot, height: 130),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _listingTitle(lot),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _listingAddress(lot),
                        style: const TextStyle(color: mute, fontSize: 12),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '₱${_formatAmount(lot.rentPerMonth)}/mo · ${lot.areaSqm} sqm',
                        style: const TextStyle(
                          color: forest,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Listed by ${lot.owner}',
                        style: const TextStyle(color: mute, fontSize: 11.5),
                      ),
                      if (lot.contact.isNotEmpty)
                        Text(
                          'Contact ${lot.contact}',
                          style: const TextStyle(color: mute, fontSize: 11.5),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(color: mute, fontSize: 12)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 9),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => _openListingDetails(
                  context,
                  city: widget.city,
                  lot: lot,
                  index: index,
                  savedListings: widget.savedListings,
                  inquiries: widget.inquiries,
                  onToggleSave: widget.onRemoveListing,
                  onSetInquiry: widget.onSetInquiry,
                  onSelectCategory: widget.onSelectCategoryFilter,
                ),
                style: TextButton.styleFrom(foregroundColor: forest),
                child: const Text('View details'),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => widget.onShowOnMap(index),
                icon: const Icon(Icons.place, size: 18),
                label: const Text('Show on map'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFD7263D),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _outlined(String label, VoidCallback onTap) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: forest,
      side: const BorderSide(color: line),
    ),
    child: Text(label, style: const TextStyle(fontSize: 13)),
  );

  Widget _filled(String label, VoidCallback onTap) => FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(backgroundColor: forest),
    child: Text(label, style: const TextStyle(fontSize: 13)),
  );

  @override
  Widget build(BuildContext context) {
    final lotCount = widget.city.lots.length;
    final sites = widget.savedSites.keys
        .map((id) => widget.result.cell(id))
        .whereType<SiteCell>()
        .toList()
      ..sort((a, b) => a.score.compareTo(b.score));
    final listings =
        widget.savedListings.where((i) => i >= 0 && i < lotCount).toList()
          ..sort();

    final List<Widget> body;
    if (_tab == 0) {
      body = listings.isEmpty
          ? const [
              _EmptyState(
                title: 'No saved listings yet',
                message:
                    'Open Available space on a block and choose Save on a listing.',
              ),
            ]
          : [
              for (final index in listings)
                _listingCard(
                  index,
                  note: widget.inquiries[index] == true
                      ? 'Inquiry sent. See the Message tab.'
                      : null,
                  actions: [
                    _outlined('Remove', () => widget.onRemoveListing(index)),
                    widget.inquiries[index] == true
                        ? _outlined(
                            'Unsend',
                            () => widget.onSetInquiry(index, false),
                          )
                        : _filled(
                            'Send inquiry',
                            () => widget.onSetInquiry(index, true),
                          ),
                  ],
                ),
            ];
    } else {
      body = sites.isEmpty
          ? const [
              _EmptyState(
                title: 'No saved sites yet',
                message: 'Select a block on the map and choose Save site.',
              ),
            ]
          : [for (final cell in sites) _siteCard(cell)];
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      children: [
        const _PageHeading(
          title: 'Saved',
          subtitle: 'Your saved listings and saved sites.',
        ),
        _SegmentSelector(
          labels: [
            _count('Listings', listings.length),
            _count('Sites', sites.length),
          ],
          selectedIndex: _tab,
          onSelected: (index) => setState(() => _tab = index),
        ),
        const SizedBox(height: 14),
        ...body,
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
    this.embedded = false,
    required this.resident,
    required this.savedCount,
    required this.notificationsEnabled,
    required this.onResidentChanged,
    required this.onNotificationsChanged,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  /// True when shown as the Profile tab rather than a pushed page.
  final bool embedded;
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
      appBar: widget.embedded
          ? null
          : AppBar(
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
    required this.savedListings,
    required this.onSetInquiry,
    required this.onSaveListing,
    required this.onShowOnMap,
    this.onSelectCategoryFilter,
  });

  final ValueChanged<int> onShowOnMap;
  final ValueChanged<String>? onSelectCategoryFilter;
  final CityData city;
  final SiteCell cell;

  /// Listing index to whether the inquiry is sent (false means unsent).
  final Map<int, bool> inquiries;
  final Set<int> savedListings;
  final void Function(int index, bool sent) onSetInquiry;
  final ValueChanged<int> onSaveListing;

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
                              'Available space',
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              _PhotoGallery(lot: listing.lot, height: 170),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: _SaveBubble(
                                  saved: savedListings.contains(listing.index),
                                  onTap: () => onSaveListing(listing.index),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  _listingTitle(listing.lot),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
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
                          const SizedBox(height: 4),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 1),
                                child: Icon(
                                  Icons.place_outlined,
                                  size: 15,
                                  color: mute,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  _listingAddress(listing.lot),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 19, top: 2),
                            child: Text(
                              '${listing.meters} m from this block · Listed by ${listing.lot.owner}',
                              style: const TextStyle(color: mute, fontSize: 11.5),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _ListingTag('${listing.lot.areaSqm} sqm'),
                              for (final feature in listing.lot.features.take(3))
                                _ListingTag(feature),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => onShowOnMap(listing.index),
                              icon: const Icon(Icons.place, size: 18),
                              label: const Text('Show exact location on map'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFD7263D),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _openListingDetails(
                                    context,
                                    city: city,
                                    lot: listing.lot,
                                    index: listing.index,
                                    savedListings: savedListings,
                                    inquiries: inquiries,
                                    onToggleSave: onSaveListing,
                                    onSetInquiry: onSetInquiry,
                                    onSelectCategory: onSelectCategoryFilter,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: forest,
                                    side: const BorderSide(color: line),
                                  ),
                                  child: const Text('View details'),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: inquiries[listing.index] == true
                                    ? OutlinedButton(
                                        onPressed: () =>
                                            onSetInquiry(listing.index, false),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: forest,
                                          side: const BorderSide(color: line),
                                        ),
                                        child: const Text('Inquiry sent ✓'),
                                      )
                                    : FilledButton(
                                        onPressed: () =>
                                            onSetInquiry(listing.index, true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: forest,
                                        ),
                                        child: const Text('Send inquiry'),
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

/// "Discover the area": an overall score and a bar for each everyday need,
/// estimated from the places around the listing.
class _AreaRatingsCard extends StatelessWidget {
  const _AreaRatingsCard({required this.area, this.onSelectCategory});

  final AreaInfo area;
  final ValueChanged<String>? onSelectCategory;

  static const icons = <String, IconData>{
    'Transport': Icons.directions_bus_rounded,
    'Healthcare': Icons.local_hospital_outlined,
    'Education': Icons.school_outlined,
    'Parking': Icons.local_parking_rounded,
    'Shopping': Icons.shopping_cart_outlined,
    'Grocery': Icons.local_grocery_store_outlined,
    'Leisure': Icons.pool_outlined,
    'Parks': Icons.park_outlined,
  };

  Widget _bar(AreaRating rating) => InkWell(
        onTap: () => onSelectCategory?.call(rating.label),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: mist,
                    child: Icon(icons[rating.label] ?? Icons.place_outlined,
                        size: 16, color: forest),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      rating.label,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: mute, fontSize: 13),
                    ),
                  ),
                  Text(
                    '${rating.count}',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (rating.count / 5).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: mist,
                  valueColor: const AlwaysStoppedAnimation(forest),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ratings = area.ratings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < ratings.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _bar(ratings[i])),
                const SizedBox(width: 18),
                Expanded(
                  child: i + 1 < ratings.length
                      ? _bar(ratings[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "What's nearby": the closest schools, hospitals, markets and other places
/// with their distance from the listing.
class _NearbyList extends StatelessWidget {
  const _NearbyList({
    required this.places,
    required this.expanded,
    required this.onToggle,
  });

  final List<NearbyPlace> places;
  final bool expanded;
  final VoidCallback onToggle;

  static const _icons = <String, IconData>{
    'School': Icons.school_outlined,
    'Hospital or clinic': Icons.local_hospital_outlined,
    'Market': Icons.storefront_outlined,
    'Mall or supermarket': Icons.shopping_bag_outlined,
    'Park or plaza': Icons.park_outlined,
    'Transport terminal': Icons.directions_bus_rounded,
    'Government office': Icons.account_balance_outlined,
    'Church': Icons.church_outlined,
  };

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return const Text(
        'No places on record near this listing yet.',
        style: TextStyle(color: mute, fontSize: 12.5),
      );
    }
    final shown = expanded
        ? places
        : places.take(AreaInfo.collapsedCount).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: line),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: line),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: mist,
                        child: Icon(
                          _icons[shown[i].category] ?? Icons.place_outlined,
                          size: 19,
                          color: forest,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shown[i].name,
                              style: const TextStyle(
                                color: forest,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              shown[i].category,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: mist,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          shown[i].distanceLabel,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (places.length > AreaInfo.collapsedCount)
          TextButton(
            onPressed: onToggle,
            style: TextButton.styleFrom(
              foregroundColor: forest,
              padding: const EdgeInsets.only(top: 6),
            ),
            child: Text(expanded ? 'View less' : 'View more'),
          ),
      ],
    );
  }
}

/// Chat with a space owner about one inquiry. Messages go to the website
/// through Firestore and the owner's replies come back the same way.
class _InquiryChatPage extends StatefulWidget {
  const _InquiryChatPage({
    required this.lot,
    required this.docId,
    required this.pending,
  });

  final CommercialLot lot;
  final String docId;

  /// Messages sent from this device and not yet confirmed by the website.
  final List<ChatMessage> pending;

  @override
  State<_InquiryChatPage> createState() => _InquiryChatPageState();
}

class _InquiryChatPageState extends State<_InquiryChatPage> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  late final Stream<InquiryThread?> _stream = InquiryService.watchThread(
    widget.docId,
  );
  bool _sending = false;
  int _shown = 0;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final id = await InquiryService.sendMessage(
        inquiryDocId: widget.docId,
        body: text,
      );
      widget.pending.add(
        ChatMessage(
          id: id,
          fromOwner: false,
          body: text,
          sentAt: DateTime.now(),
        ),
      );
      _controller.clear();
    } catch (_) {
      if (mounted) {
        _showMessage(
          context,
          'Message not sent. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _time(DateTime? value) {
    if (value == null) return '';
    final h = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final m = value.minute.toString().padLeft(2, '0');
    return '$h:$m ${value.hour < 12 ? 'AM' : 'PM'}';
  }

  Widget _bubble(ChatMessage message, {required bool sending}) {
    final mine = !message.fromOwner;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? forest : Colors.white,
          border: mine ? null : Border.all(color: line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.body,
              style: TextStyle(
                color: mine ? Colors.white : Colors.black87,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sending ? 'Sending…' : _time(message.sentAt),
              style: TextStyle(
                fontSize: 10.5,
                color: mine ? Colors.white70 : mute,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lot = widget.lot;
    return Scaffold(
      backgroundColor: paper,
      appBar: AppBar(
        backgroundColor: paper,
        foregroundColor: forest,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lot.owner,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              '${lot.type} · ${lot.barangay}',
              style: const TextStyle(fontSize: 12, color: mute),
            ),
          ],
        ),
      ),
      body: StreamBuilder<InquiryThread?>(
        stream: _stream,
        builder: (context, snapshot) {
          final thread = snapshot.data;
          final delivered = <ChatMessage>[...?thread?.messages];
          final ids = {for (final m in delivered) m.id};
          final waiting = [
            for (final m in widget.pending)
              if (!ids.contains(m.id)) m,
          ];
          final total = delivered.length + waiting.length;
          if (total != _shown) {
            _shown = total;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_scroll.hasClients) {
                _scroll.animateTo(
                  _scroll.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                );
              }
            });
          }
          final closed = thread?.closed ?? false;
          return Column(
            children: [
              if (thread == null)
                Container(
                  width: double.infinity,
                  color: const Color(0xFFFFF4D6),
                  padding: const EdgeInsets.all(10),
                  child: const Text(
                    'Your inquiry is on its way to the owner. Messages are '
                    'delivered when the owner opens the TerraGenPH portal.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(14),
                  children: [
                    for (final m in delivered) _bubble(m, sending: false),
                    for (final m in waiting) _bubble(m, sending: true),
                  ],
                ),
              ),
              if (closed)
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.all(14),
                  child: const Text(
                    'The owner closed this conversation.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mute),
                  ),
                )
              else
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: 'Message ${lot.owner}',
                              counterText: '',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: const BorderSide(color: line),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sending ? null : _send,
                          icon: const Icon(Icons.send, size: 20),
                          style: IconButton.styleFrom(backgroundColor: forest),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
