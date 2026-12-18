import 'package:flutter/material.dart';
import '../../models/product.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/product_viewmodel.dart';

/// AddEditProductScreen provides a comprehensive form for creating new listings
/// or editing existing ones with live validation and Sell vs. Donate mode switching.
/// Connected to Layer 2 ProductViewModel & AuthViewModel.
class AddEditProductScreen extends StatefulWidget {
  final Product? productToEdit;

  const AddEditProductScreen({
    super.key,
    this.productToEdit,
  });

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;

  late ListingType _listingType;
  late String _selectedCategory;
  late ProductCondition _selectedCondition;
  late String _selectedImageUrl;

  bool _isEditing = false;
  bool _isSaving = false;

  final List<String> _categories = [
    'Clothing',
    'Electronics',
    'Books',
    'Home',
    'Accessories',
  ];

  // Preset curated sample photos for quick aesthetic selection
  final List<Map<String, String>> _sampleImagePresets = [
    {
      'name': 'Denim',
      'url':
          'https://images.unsplash.com/photo-1576995853123-5a10305d93c0?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Headphones',
      'url':
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Eco Books',
      'url':
          'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Ceramic Pot',
      'url':
          'https://images.unsplash.com/photo-1485955900006-10f4d324d411?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Backpack',
      'url':
          'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Bamboo Kit',
      'url':
          'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'E-Reader',
      'url':
          'https://images.unsplash.com/photo-1592434134753-a70baf7979d5?w=600&auto=format&fit=crop&q=80',
    },
    {
      'name': 'Messenger Bag',
      'url':
          'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=600&auto=format&fit=crop&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.productToEdit;
    _isEditing = p != null;

    _titleController = TextEditingController(text: p?.title ?? '');
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _priceController = TextEditingController(
      text: (p != null && !p.isFree) ? p.price.toStringAsFixed(2) : '',
    );

    _listingType = p?.listingType ?? ListingType.sell;
    _selectedCategory = p?.category ?? 'Clothing';
    _selectedCondition = p?.condition ?? ProductCondition.likeNew;
    _selectedImageUrl = p?.imageUrl ?? _sampleImagePresets.first['url']!;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _onListingTypeChanged(ListingType? type) {
    if (type == null) return;
    setState(() {
      _listingType = type;
      if (type == ListingType.donate) {
        _priceController.text = '0.00';
      } else {
        if (_priceController.text == '0.00' || _priceController.text.isEmpty) {
          _priceController.clear();
        }
      }
    });
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final authViewModel = AuthViewModel();
    final productViewModel = ProductViewModel();
    final user = authViewModel.currentUser;
    final userName = user?.name ?? 'Arfa Karim';
    final userEmail = user?.email ?? 'arfa@ecocycle.org';

    final double price = _listingType == ListingType.donate
        ? 0.0
        : (double.tryParse(_priceController.text.trim()) ?? 0.0);

    if (_isEditing) {
      final updated = widget.productToEdit!.copyWith(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory,
        condition: _selectedCondition,
        listingType: _listingType,
        price: price,
        imageUrl: _selectedImageUrl,
      );

      final success = await productViewModel.updateProduct(updated);

      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Listing updated successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(productViewModel.errorMessage ?? 'Failed to update listing.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } else {
      final newProduct = Product(
        id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: price,
        listingType: _listingType,
        category: _selectedCategory,
        condition: _selectedCondition,
        status: ProductStatus.available,
        imageUrl: _selectedImageUrl,
        sellerName: userName,
        sellerEmail: userEmail,
        location: 'Central Library Box',
        postedDate: DateTime.now(),
        isUserListing: true,
        savedCount: 0,
      );

      final success = await productViewModel.addProduct(newProduct);

      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _listingType == ListingType.donate
                  ? 'Donation item published! You earned +80 Eco Points 🌱'
                  : 'Item listed for sale! You earned +50 Eco Points 🌿',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(productViewModel.errorMessage ?? 'Failed to publish listing.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Listing' : 'List an Item'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image Selector & Live Preview
                _buildImageSelector(),
                const SizedBox(height: 20),

                // Listing Type Toggle: Sell vs Donate
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.chipBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildTypeSegment(
                          title: 'Sell Item',
                          icon: Icons.sell_rounded,
                          type: ListingType.sell,
                        ),
                      ),
                      Expanded(
                        child: _buildTypeSegment(
                          title: 'Donate (Free)',
                          icon: Icons.volunteer_activism_rounded,
                          type: ListingType.donate,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Title Input
                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Product Name / Title *',
                    hintText: 'e.g. Vintage Denim Jacket',
                    prefixIcon: Icon(Icons.title_rounded, color: AppColors.primary),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please enter a product title';
                    }
                    if (val.trim().length < 3) {
                      return 'Title must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Dropdown
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category *',
                    prefixIcon: Icon(Icons.category_outlined, color: AppColors.primary),
                  ),
                  items: _categories.map((cat) {
                    return DropdownMenuItem(
                      value: cat,
                      child: Text(cat),
                    );
                  }).toList(),
                  onChanged: (newCat) {
                    if (newCat != null) {
                      setState(() {
                        _selectedCategory = newCat;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Condition Dropdown
                DropdownButtonFormField<ProductCondition>(
                  isExpanded: true,
                  initialValue: _selectedCondition,
                  decoration: const InputDecoration(
                    labelText: 'Item Condition *',
                    prefixIcon: Icon(Icons.eco_outlined, color: AppColors.primary),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: ProductCondition.likeNew,
                      child: Text('Like New (Pristine, barely used)', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: ProductCondition.good,
                      child: Text('Good (Gently used, functional)', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: ProductCondition.fair,
                      child: Text('Fair (Shows signs of wear)', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (newCondition) {
                    if (newCondition != null) {
                      setState(() {
                        _selectedCondition = newCondition;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Price Field (or Free Badge)
                if (_listingType == ListingType.donate)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.accent),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.check_circle_rounded, color: AppColors.primary),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Free Donation: Price is automatically set to \$0.00 to support our community.',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Price (USD) *',
                      hintText: 'e.g. 15.00',
                      prefixIcon: Icon(Icons.attach_money_rounded, color: AppColors.primary),
                    ),
                    validator: (val) {
                      if (_listingType == ListingType.donate) return null;
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter a price for sale items';
                      }
                      final parsed = double.tryParse(val.trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Please enter a valid price greater than 0';
                      }
                      return null;
                    },
                  ),
                const SizedBox(height: 16),

                // Description Input
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Full Description *',
                    hintText:
                        'Describe material, dimensions, gentle wear, reason for giving away...',
                    alignLabelWithHint: true,
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Please provide a description';
                    }
                    if (val.trim().length < 10) {
                      return 'Description must be at least 10 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 28),

                // Submit Button
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveProduct,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(_isEditing ? Icons.save_rounded : Icons.publish_rounded),
                    label: Text(
                      _isSaving
                          ? 'Saving...'
                          : (_isEditing ? 'Save Changes' : 'Publish Circular Listing'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSegment({
    required String title,
    required IconData icon,
    required ListingType type,
  }) {
    final isSelected = _listingType == type;

    return GestureDetector(
      onTap: () => _onListingTypeChanged(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(20),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Product Visual',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),

        // Live Selected Image Preview
        Container(
          height: 170,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                _selectedImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.primaryContainer,
                  child: const Center(
                    child: Icon(Icons.image_outlined, size: 48, color: AppColors.primary),
                  ),
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(160),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 14, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text(
                        'Active Visual',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Horizontally scrollable sample thumbnails to choose from
        SizedBox(
          height: 60,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _sampleImagePresets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final preset = _sampleImagePresets[index];
              final isSelected = _selectedImageUrl == preset['url'];

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedImageUrl = preset['url']!;
                  });
                },
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 2.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    preset['url']!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppColors.secondaryLight,
                      child: const Icon(Icons.eco_rounded, size: 20),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
