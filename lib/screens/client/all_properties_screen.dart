import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/property_provider.dart';
import '../../utils/app_colors.dart';
import 'widgets/property_card.dart';

/// Full results list for the current catalogue view on the home screen:
/// it respects the active search query, category, and filters because it
/// renders the same [PropertyProvider.properties] state.
class AllPropertiesScreen extends StatelessWidget {
  const AllPropertiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final propertyProvider = Provider.of<PropertyProvider>(context);
    final properties = propertyProvider.properties;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: < All Property
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.maybePop(context),
                    child: Padding(
                      padding: const EdgeInsets.all(6.0),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'All Property',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 32),
                child: Text(
                  propertyProvider.isLoading
                      ? 'Loading properties...'
                      : '${properties.length} ${properties.length == 1 ? 'property' : 'properties'} found',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: propertyProvider.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppColors.primary),
                      )
                    : properties.isEmpty
                        ? Center(
                            child: Text(
                              'No properties found',
                              style: GoogleFonts.poppins(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.builder(
                            itemCount: properties.length,
                            itemBuilder: (context, index) {
                              return PropertyCard(
                                property: properties[index],
                                isHorizontal: false,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
