import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/marketplace.dart';
import '../../models/tag.dart';
import '../../services/marketplace_service.dart';
import '../../services/map_config_service.dart';
import '../services/tag_service.dart';

class AddEditOutletScreen extends StatefulWidget {
  const AddEditOutletScreen({super.key, this.outlet});

  final Outlet? outlet;

  @override
  State<AddEditOutletScreen> createState() => _AddEditOutletScreenState();
}

class _AddEditOutletScreenState extends State<AddEditOutletScreen> {
  final _service = MarketplaceService();
  final _tagService = TagService();
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _contactController;
  late final TextEditingController _emailController;
  late final TextEditingController _openingHoursController;

  double? _latitude;
  double? _longitude;
  bool _isSubmitting = false;
  bool _isLocating = false;
  bool _mapsAvailable = false;
  bool _checkingMaps = true;
  String? _errorMessage;
  String _outletType = 'depot';
  bool _acceptsOnlineOrders = false;
  List<Tag> _tagOptions = const [];
  late Set<int> _selectedTagIds;
  bool _tagsLoading = true;

  bool get _isEditing => widget.outlet != null;
  bool get _hasLocation => _latitude != null && _longitude != null;

  static const _outletTypeLabels = <String, String>{
    'depot': 'Depot / Warehouse',
    'retail_outlet': 'Retail Outlet',
    'collection_hub': 'Collection Hub',
  };

  @override
  void initState() {
    super.initState();
    final outlet = widget.outlet;
    _nameController = TextEditingController(text: outlet?.name);
    _descriptionController = TextEditingController(text: outlet?.description);
    _contactController = TextEditingController(text: outlet?.contact);
    _emailController = TextEditingController(text: outlet?.email);
    _openingHoursController = TextEditingController(text: outlet?.openingHours);
    _latitude = outlet?.latitude;
    _longitude = outlet?.longitude;
    _outletType = outlet?.outletType ?? 'depot';
    _acceptsOnlineOrders = outlet?.acceptsOnlineOrders ?? false;
    _selectedTagIds = {...(outlet?.tagIds ?? const <int>[])};
    _loadTags();
    _loadMapConfig();
  }

  Future<void> _loadMapConfig() async {
    final available = await MapConfigService.hasEmbeddedMaps();
    if (mounted) {
      setState(() {
        _mapsAvailable = available;
        _checkingMaps = false;
      });
    }
  }

  Future<void> _loadTags() async {
    try {
      final tags = await _tagService.fetchTags(category: 'outlet');
      if (mounted) {
        setState(() {
          _tagOptions = tags;
          _tagsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _tagsLoading = false);
    }
  }

  void _showLocationMessage(BuildContext context, String message,
      {bool openSettings = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: openSettings
            ? SnackBarAction(
                label: 'Settings',
                onPressed: () => Geolocator.openAppSettings(),
              )
            : null,
      ),
    );
  }

  /// Shared by the form and the map sheet so both handle denial, disabled
  /// services and plugin errors without taking the app down.
  Future<LatLng?> _resolveCurrentLatLng(BuildContext context) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!context.mounted) return null;
    if (!serviceEnabled) {
      _showLocationMessage(
          context, 'Turn on device location services to set your outlet pin.');
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (!context.mounted) return null;
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (!context.mounted) return null;
    }
    if (permission == LocationPermission.denied) {
      _showLocationMessage(context,
          'Location permission is needed to set your outlet position.');
      return null;
    }
    if (permission == LocationPermission.deniedForever) {
      _showLocationMessage(context,
          'Location access is blocked. Enable it in app settings, then try again.',
          openSettings: true);
      return null;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      if (!context.mounted) return null;
      _showLocationMessage(
          context, 'Could not get your location. Enter the pin manually.');
      return null;
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isLocating = true);
    final position = await _resolveCurrentLatLng(context);
    if (position != null && mounted) {
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _errorMessage = null;
      });
    }
    if (mounted) setState(() => _isLocating = false);
  }

  Future<void> _pickOnMap() async {
    if (_checkingMaps) return;
    final start = LatLng(_latitude ?? 0.3476, _longitude ?? 32.5825);
    final picked = await showModalBottomSheet<LatLng>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (context) => _MapPinPicker(
        initial: start,
        embeddedMap: _mapsAvailable,
        onUseCurrent: () => _resolveCurrentLatLng(context),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _latitude = picked.latitude;
        _longitude = picked.longitude;
        _errorMessage = null;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_hasLocation) {
      setState(() => _errorMessage =
          'Location is required. Use Current or pick a pin on the map, then confirm it.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      if (_isEditing) {
        await _service.updateOutlet(
          widget.outlet!.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          outletType: _outletType,
          acceptsOnlineOrders: _acceptsOnlineOrders,
          openingHours: _openingHoursController.text.trim(),
          latitude: _latitude,
          longitude: _longitude,
          contact: _contactController.text.trim(),
          email: _emailController.text.trim(),
          tagIds: _selectedTagIds.toList(),
        );
      } else {
        await _service.createOutlet(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          outletType: _outletType,
          acceptsOnlineOrders: _acceptsOnlineOrders,
          openingHours: _openingHoursController.text.trim(),
          latitude: _latitude!,
          longitude: _longitude!,
          contact: _contactController.text.trim(),
          email: _emailController.text.trim(),
          tagIds: _selectedTagIds.toList(),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing
                ? 'Outlet updated successfully.'
                : 'Outlet created successfully.'),
            backgroundColor: FamaColors.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      setState(() => _errorMessage =
          'Could not save this outlet. Please check your details and try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _openingHoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Outlet' : 'Add Outlet')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Outlet name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _outletType,
                  decoration: const InputDecoration(
                    labelText: 'What best describes this location?',
                  ),
                  items: _outletTypeLabels.entries
                      .map((e) =>
                          DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) => setState(() => _outletType = v ?? 'depot'),
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _acceptsOnlineOrders,
                  onChanged: (v) => setState(() => _acceptsOnlineOrders = v),
                  title: const Text('Accepts Online Orders',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text(
                    'Farmers can order and pay before pickup or delivery.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _openingHoursController,
                  decoration: const InputDecoration(
                    labelText: 'Opening Hours (optional)',
                    hintText: 'e.g. Mon-Sat 8:00 AM - 6:00 PM',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'Contact phone number'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Email (optional)'),
                ),
                const SizedBox(height: 20),
                Text('Categories / Tags',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                if (_tagsLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(minHeight: 2),
                  )
                else if (_tagOptions.isEmpty)
                  const Text('No outlet tags available yet.',
                      style: TextStyle(color: FamaColors.outline, fontSize: 12))
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _tagOptions.map((tag) {
                      final selected = _selectedTagIds.contains(tag.id);
                      return FilterChip(
                        label: Text(tag.name),
                        selected: selected,
                        onSelected: (_) => setState(() {
                          if (selected) {
                            _selectedTagIds.remove(tag.id);
                          } else {
                            _selectedTagIds.add(tag.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _hasLocation
                        ? const Color(0xFFF0FDF4)
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _hasLocation
                          ? const Color(0xFFA7F3D0)
                          : const Color(0xFFFDE68A),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _hasLocation
                                ? Icons.check_circle
                                : Icons.location_on_outlined,
                            color: _hasLocation
                                ? FamaColors.primary
                                : Colors.amber.shade800,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _hasLocation
                                  ? 'Location confirmed: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                                  : 'Location required. Place a pin before saving.',
                              style: TextStyle(
                                color: _hasLocation
                                    ? FamaColors.onBackground
                                    : Colors.amber.shade900,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _isLocating ? null : _useCurrentLocation,
                              icon: _isLocating
                                  ? const SizedBox(
                                      height: 14,
                                      width: 14,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2))
                                  : const Icon(Icons.my_location, size: 16),
                              label: const Text('Use Current'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _pickOnMap,
                              icon: const Icon(Icons.map_outlined, size: 16),
                              label: const Text('Pick on Map'),
                            ),
                          ),
                        ],
                      ),
                      if (_mapsAvailable && _hasLocation) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            height: 140,
                            child: IgnorePointer(
                              child: GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: LatLng(_latitude!, _longitude!),
                                  zoom: 14,
                                ),
                                markers: {
                                  Marker(
                                    markerId: const MarkerId('outlet'),
                                    position: LatLng(_latitude!, _longitude!),
                                  ),
                                },
                                zoomControlsEnabled: false,
                                liteModeEnabled: false,
                                myLocationButtonEnabled: false,
                                myLocationEnabled: false,
                              ),
                            ),
                          ),
                        ),
                      ] else if (_hasLocation && !_checkingMaps) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Map preview is unavailable until a Google Maps key is configured. '
                          'The confirmed coordinates are still saved.',
                          style: TextStyle(
                              fontSize: 11, color: FamaColors.outline),
                        ),
                      ],
                    ],
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(_errorMessage!,
                      style: const TextStyle(color: FamaColors.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: (_isSubmitting || !_hasLocation) ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_isEditing ? 'Save Changes' : 'Create Outlet'),
                ),
                if (!_hasLocation)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Confirm a map location to enable saving.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: FamaColors.outline),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPinPicker extends StatefulWidget {
  const _MapPinPicker({
    required this.initial,
    required this.embeddedMap,
    required this.onUseCurrent,
  });

  final LatLng initial;
  final bool embeddedMap;
  final Future<LatLng?> Function() onUseCurrent;

  @override
  State<_MapPinPicker> createState() => _MapPinPickerState();
}

class _MapPinPickerState extends State<_MapPinPicker> {
  late LatLng _picked;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  @override
  void initState() {
    super.initState();
    _picked = widget.initial;
    _latController = TextEditingController(
      text: _picked.latitude.toStringAsFixed(6),
    );
    _lngController = TextEditingController(
      text: _picked.longitude.toStringAsFixed(6),
    );
  }

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  Future<void> _useCurrent() async {
    final position = await widget.onUseCurrent();
    if (position == null || !mounted) return;
    setState(() {
      _picked = position;
      _latController.text = position.latitude.toStringAsFixed(6);
      _lngController.text = position.longitude.toStringAsFixed(6);
    });
  }

  void _confirm() {
    if (!widget.embeddedMap) {
      final lat = double.tryParse(_latController.text.trim());
      final lng = double.tryParse(_lngController.text.trim());
      if (lat == null ||
          lng == null ||
          lat < -90 ||
          lat > 90 ||
          lng < -180 ||
          lng > 180) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Enter valid latitude (-90 to 90) and longitude (-180 to 180).'),
          ),
        );
        return;
      }
      _picked = LatLng(lat, lng);
    }
    Navigator.of(context).pop(_picked);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Pick outlet location',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        widget.embeddedMap
                            ? 'Tap the map or drag the pin, then confirm.'
                            : 'Enter coordinates or use your current location.',
                        style: const TextStyle(
                            fontSize: 12, color: FamaColors.outline),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          if (widget.embeddedMap)
            Expanded(
              child: GoogleMap(
                initialCameraPosition:
                    CameraPosition(target: _picked, zoom: 14),
                onTap: (pos) => setState(() => _picked = pos),
                markers: {
                  Marker(
                    markerId: const MarkerId('picked'),
                    position: _picked,
                    draggable: true,
                    onDragEnd: (pos) => setState(() => _picked = pos),
                  ),
                },
                // Don't ask the map plugin for location; the form handles
                // permission explicitly through _useCurrent instead.
                myLocationButtonEnabled: false,
                myLocationEnabled: false,
              ),
            )
          else
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: const Text(
                        'Interactive map is unavailable until a Google Maps key is configured. '
                        'Use your current location or enter the depot coordinates manually.',
                        style:
                            TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _latController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        helperText: 'Uganda is around 0 to 4 degrees north',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _lngController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        helperText: 'Uganda is around 29 to 35 degrees east',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Selected: ${_picked.latitude.toStringAsFixed(5)}, ${_picked.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _useCurrent,
                        icon: const Icon(Icons.my_location, size: 16),
                        label: const Text('Use Current'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _confirm,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Confirm Location'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
