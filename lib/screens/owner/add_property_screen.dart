import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../models/property_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/property_provider.dart';
import '../../utils/app_colors.dart';

class AddPropertyScreen extends StatefulWidget {
  final PropertyModel? propertyToEdit;

  const AddPropertyScreen({super.key, this.propertyToEdit});

  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends State<AddPropertyScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _addressController = TextEditingController();
  final _bedroomsController = TextEditingController(text: '3');
  final _bathroomsController = TextEditingController(text: '2');
  final _kitchensController = TextEditingController(text: '1');
  final _sqftController = TextEditingController(text: '1800');
  final _imageUrlController = TextEditingController();

  String _selectedType = 'Apartment';
  bool _isFeatured = false;
  bool _initializedFromArgs = false;

  final List<String> _types = ['Apartment', 'House', 'Office', 'Land'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedFromArgs) return;
    _initializedFromArgs = true;

    final arg = ModalRoute.of(context)?.settings.arguments;
    final PropertyModel? prop = widget.propertyToEdit ??
        (arg is PropertyModel ? arg : null);
    if (prop != null) {
      _titleController.text = prop.title;
      _priceController.text = prop.price.round().toString();
      _addressController.text = prop.address;
      _bedroomsController.text = prop.bedrooms.toString();
      _bathroomsController.text = prop.bathrooms.toString();
      _kitchensController.text = prop.kitchens.toString();
      _sqftController.text = prop.sqft.round().toString();
      _imageUrlController.text = prop.imageUrl;
      _selectedType = _types.contains(prop.type) ? prop.type : 'Apartment';
      _isFeatured = prop.isFeatured;
    }
  }

  PropertyModel? get _editingProperty {
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (widget.propertyToEdit != null) return widget.propertyToEdit;
    if (arg is PropertyModel) return arg;
    return null;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _addressController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _kitchensController.dispose();
    _sqftController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final propertyProvider = Provider.of<PropertyProvider>(context, listen: false);

    final editing = _editingProperty;
    final String ownerId = editing?.ownerId ??
        authProvider.user?.uid ??
        'owner_${DateTime.now().millisecondsSinceEpoch}';

    final String imgUrl = _imageUrlController.text.trim().isNotEmpty
        ? _imageUrlController.text.trim()
        : 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=800&q=80';

    final String addressText = _addressController.text.trim();
    double? lat = editing?.latitude;
    double? lng = editing?.longitude;

    if (lat == null || lng == null) {
      final lower = addressText.toLowerCase();
      if (lower.contains('los angeles') || lower.contains('la')) {
        lat = 34.0522;
        lng = -118.2437;
      } else if (lower.contains('austin')) {
        lat = 30.2672;
        lng = -97.7431;
      } else if (lower.contains('miami')) {
        lat = 25.7617;
        lng = -80.1918;
      } else if (lower.contains('chicago')) {
        lat = 41.8781;
        lng = -87.6298;
      } else if (lower.contains('san francisco')) {
        lat = 37.7749;
        lng = -122.4194;
      } else {
        lat = 40.7128;
        lng = -74.0060;
      }
    }

    final property = PropertyModel(
      id: editing?.id ?? 'doc_${DateTime.now().millisecondsSinceEpoch}',
      title: _titleController.text.trim(),
      type: _selectedType,
      price: double.tryParse(_priceController.text.trim()) ?? 0.0,
      address: addressText,
      bedrooms: int.tryParse(_bedroomsController.text.trim()) ?? 0,
      bathrooms: int.tryParse(_bathroomsController.text.trim()) ?? 0,
      kitchens: int.tryParse(_kitchensController.text.trim()) ?? 0,
      sqft: double.tryParse(_sqftController.text.trim()) ?? 0.0,
      imageUrl: imgUrl,
      isFeatured: _isFeatured,
      ownerId: ownerId,
      latitude: lat,
      longitude: lng,
    );

    final success = editing != null
        ? await propertyProvider.updateExistingProperty(property)
        : await propertyProvider.addNewProperty(property);

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(editing != null
                ? 'Property updated successfully.'
                : 'Property created and saved.'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save property. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final propertyProvider = Provider.of<PropertyProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _editingProperty != null ? 'Edit Property' : 'Add New Property',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Property Information',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // Title Field
              _buildTextField(
                controller: _titleController,
                label: 'Property Title',
                hint: 'e.g. Deluxe Apartment',
                icon: Icons.title,
                validator: (val) => val == null || val.isEmpty ? 'Please enter title' : null,
              ),
              const SizedBox(height: 16),

              // Property Type Dropdown
              Text(
                'Property Type',
                style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.inputBorder),
                  ),
                ),
                items: _types.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type, style: GoogleFonts.poppins(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedType = val);
                },
              ),
              const SizedBox(height: 16),

              // Price & Sqft Row
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _priceController,
                      label: 'Price (TND) *',
                      hint: 'e.g. 267000',
                      icon: Icons.attach_money,
                      keyboardType: TextInputType.number,
                      validator: (val) => val == null || val.isEmpty ? 'Enter price' : null,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildTextField(
                      controller: _sqftController,
                      label: 'Area (sqft)',
                      hint: 'e.g. 2000',
                      icon: Icons.square_foot,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Address Field
              _buildTextField(
                controller: _addressController,
                label: 'Address *',
                hint: 'e.g. 2817 Street NY, New York',
                icon: Icons.location_on_outlined,
                validator: (val) => val == null || val.isEmpty ? 'Enter address' : null,
              ),
              const SizedBox(height: 16),

              // Beds, Baths, Kitchens Row
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _bedroomsController,
                      label: 'Bedrooms',
                      hint: '4',
                      icon: Icons.bed,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildTextField(
                      controller: _bathroomsController,
                      label: 'Bathrooms',
                      hint: '3',
                      icon: Icons.bathtub_outlined,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildTextField(
                      controller: _kitchensController,
                      label: 'Kitchens',
                      hint: '1',
                      icon: Icons.kitchen_outlined,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Image URL Field
              _buildTextField(
                controller: _imageUrlController,
                label: 'Image URL (Optional)',
                hint: 'https://example.com/image.jpg',
                icon: Icons.image_outlined,
              ),
              const SizedBox(height: 16),

              // Featured Property Switch
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.inputBorder),
                ),
                child: SwitchListTile(
                  title: Text(
                    'Mark as Featured Property',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  subtitle: Text(
                    'Featured properties display prominently on the home screen',
                    style: GoogleFonts.poppins(fontSize: 11, color: AppColors.textMuted),
                  ),
                  value: _isFeatured,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) => setState(() => _isFeatured = val),
                ),
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: propertyProvider.isLoading ? null : _onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: propertyProvider.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _editingProperty != null ? 'Save Changes' : 'Publish Property',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(color: AppColors.textMuted, fontSize: 13),
            prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.inputBorder),
            ),
          ),
        ),
      ],
    );
  }
}
