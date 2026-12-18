import 'package:flutter/material.dart';
import '../../navigation/app_routes.dart';
import '../../utils/app_colors.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/eco_stat_card.dart';

/// ProfileTab presents the user's eco identity, impact score, demonstration stats,
/// settings menu, and logout with confirmation.
/// Connected to Layer 2 AuthViewModel.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.logout_rounded, color: AppColors.error),
              SizedBox(width: 10),
              Text('Log Out'),
            ],
          ),
          content: const Text(
            'Are you sure you want to log out of EcoCycle? Your saved login session will be cleared.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
              ),
              onPressed: () async {
                Navigator.pop(dialogContext); // Close dialog
                await AuthViewModel().logout(); // Clear session
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRoutes.login,
                  (route) => false,
                );
              },
              child: const Text('Confirm Logout'),
            ),
          ],
        );
      },
    );
  }

  void _showInfoDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authViewModel = AuthViewModel();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Eco Profile & Impact'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            tooltip: 'Log Out',
            onPressed: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: authViewModel,
          builder: (context, _) {
            final user = authViewModel.currentUser;
            final name = user?.name ?? 'Arfa Karim';
            final email = user?.email ?? 'arfa@ecocycle.org';
            final bio = user?.bio ??
                'Passionate about zero-waste living, circular economy, and giving pre-loved goods a second life. 🌱';
            final ecoPoints = user?.ecoPoints ?? 840;
            final impactLevel = user?.impactLevel ?? 'Planet Guardian 🌱';
            final listedCount = user?.listedItemsCount ?? 4;
            final reusedCount = user?.reusedItemsCount ?? 7;
            final donationCount = user?.donationCount ?? 3;
            final carbonSaved = user?.carbonSavedKg ?? 42.5;

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
              child: Column(
                children: [
                  // Profile Identity Header Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Column(
                      children: [
                        // Avatar with Eco Badge
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                color: AppColors.primaryContainer,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 2.5,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'A',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.accent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.eco_rounded,
                                size: 18,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Name & Email
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Impact Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryLight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.secondary,
                            ),
                          ),
                          child: Text(
                            impactLevel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Supabase Cloud Connection Status Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: authViewModel.isCloudConnected
                                ? Colors.green.shade50
                                : Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: authViewModel.isCloudConnected
                                  ? Colors.green.shade400
                                  : Colors.amber.shade400,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                authViewModel.isCloudConnected
                                    ? Icons.cloud_done_rounded
                                    : Icons.bolt_rounded,
                                size: 13,
                                color: authViewModel.isCloudConnected
                                    ? Colors.green.shade700
                                    : Colors.amber.shade800,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                authViewModel.isCloudConnected
                                    ? 'Supabase Connected'
                                    : 'Demo Mode',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: authViewModel.isCloudConnected
                                      ? Colors.green.shade800
                                      : Colors.amber.shade900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Bio
                        Text(
                          bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Eco Points & Carbon Score Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Eco Points',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$ecoPoints pts',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 38,
                          width: 1,
                          color: Colors.white24,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'Estimated CO₂ Saved',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${carbonSaved.toStringAsFixed(1)} kg',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Demonstration Stat Cards
                  Row(
                    children: [
                      Expanded(
                        child: EcoStatCard(
                          icon: Icons.inventory_2_outlined,
                          title: 'Listed Items',
                          value: '$listedCount',
                          subtitle: 'Demo stat',
                          iconColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EcoStatCard(
                          icon: Icons.loop_rounded,
                          title: 'Reused Items',
                          value: '$reusedCount',
                          subtitle: 'Demo stat',
                          iconColor: AppColors.donated,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: EcoStatCard(
                          icon: Icons.volunteer_activism_rounded,
                          title: 'Donations',
                          value: '$donationCount',
                          subtitle: 'Demo stat',
                          iconColor: AppColors.accentDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Profile Settings Section
                  Material(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.primary,
                          ),
                          title: const Text(
                            'Notification Preferences',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showInfoDialog(
                            context,
                            'Notification Preferences',
                            'Receive alerts when items matching your wishlist or categories are listed, or when someone requests your items.',
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.eco_outlined,
                            color: AppColors.primary,
                          ),
                          title: const Text(
                            'About Circular Economy',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showInfoDialog(
                            context,
                            'Circular Economy on EcoCycle',
                            'A circular economy is an economic model focused on sharing, leasing, reusing, repairing, refurbishing, and recycling existing materials and products as long as possible. By recirculating items, EcoCycle helps divert waste from landfills and lowers carbon emissions.',
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.cloud_sync_rounded,
                            color: AppColors.primary,
                          ),
                          title: const Text(
                            'Dual Backend Architecture & Status',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            authViewModel.isCloudConnected
                                ? 'REST API + Supabase BaaS (Connected)'
                                : 'REST API + Supabase (Demo Mode)',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showInfoDialog(
                            context,
                            'Dual Backend Architecture',
                            'EcoCycle integrates two backend systems concurrently:\n\n'
                            '1. REST API & Local Persistence:\n'
                            '• Dart HTTP client with 8s timeout & ApiException\n'
                            '• GET, POST, PUT, DELETE JSON networking\n'
                            '• SharedPreferences write-through cache & offline-first fallback\n\n'
                            '2. Supabase Backend-as-a-Service (BaaS):\n'
                            '• Supabase Auth (Sign Up, Sign In, PKCE Session Persistence)\n'
                            '• Cloud PostgreSQL database (profiles, products, favorites, exchanges)\n'
                            '• Row Level Security (RLS) enforcing auth.uid() = user_id\n\n'
                            'Status: ${authViewModel.isCloudConnected ? "Supabase Cloud Connected" : "Operating in Demo Mode with REST API fallback (configure credentials in lib/config/supabase_constants.dart)"}.',
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.help_outline_rounded,
                            color: AppColors.primary,
                          ),
                          title: const Text(
                            'Help & Community Rules',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _showInfoDialog(
                            context,
                            'Community Guidelines',
                            '1. Be honest regarding item condition.\n2. Respect scheduled exchanges at public drop-offs.\n3. Prioritize kindness, zero-waste, and community spirit.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error, width: 1.2),
                      ),
                      onPressed: () => _showLogoutConfirmation(context),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text(
                        'Log Out of EcoCycle',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
