// final_project/lib/features/profile/screens/address_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:final_project/providers/user_profile_provider.dart';
import 'package:final_project/models/appwrite_address.dart';
import 'package:final_project/features/profiles/screens/add_edit_address_list_screen.dart';

class AddressListScreen extends StatefulWidget {
  static const String routeName = '/profile/addresses';
  const AddressListScreen({super.key});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  @override
  void initState() {
    super.initState();
    // Load the list of addresses when the screen is initialized if not already loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
      if (profileProvider.addresses.isEmpty && !profileProvider.isLoadingAddresses) {
        profileProvider.loadAddresses(profileProvider.userProfile!.userId);
      }
    });
  }

  void _navigateToAddEditAddressScreen({AppwriteAddress? addressToEdit}) {
    Navigator.of(context).pushNamed(
      AddEditAddressScreen.routeName,
      arguments: {'addressToEdit': addressToEdit},
    ).then((result) {
      // Reload the address list after adding/editing successfully
      if (result == true) { // Assume AddEditAddressScreen returns true if changes were made
        final profileProvider = Provider.of<UserProfileProvider>(context, listen: false);
        if (profileProvider.userProfile != null) {
          profileProvider.loadAddresses(profileProvider.userProfile!.userId);
        }
      }
    });
  }

  Future<void> _deleteAddress(BuildContext context, UserProfileProvider provider, AppwriteAddress address) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Text('Are you sure you want to delete the address "${address.recipientName} - ${address.streetAddress}"?'),
        actions: <Widget>[
          TextButton(child: const Text('Cancel'), onPressed: () => Navigator.of(ctx).pop(false)),
          TextButton(
            child: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await provider.deleteAddress(address.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Address deleted successfully!' : 'Error deleting address: ${provider.error ?? ""}'),
            backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _setAsDefault(BuildContext context, UserProfileProvider provider, AppwriteAddress address) async {
    if (address.isDefault) return; // Do nothing if already default

    final success = await provider.setAddressAsDefault(address.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Set as default address successfully!' : 'Error: ${provider.error ?? ""}'),
          backgroundColor: success ? Colors.green : Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Address Book', style: theme.appBarTheme.titleTextStyle),
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 1,
        iconTheme: theme.appBarTheme.iconTheme,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_location_alt_outlined),
            tooltip: "Add new address",
            onPressed: () => _navigateToAddEditAddressScreen(),
          ),
        ],
      ),
      body: Consumer<UserProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.isLoadingAddresses && profileProvider.addresses.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (profileProvider.error != null && profileProvider.addresses.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, color: theme.colorScheme.error, size: 40),
                    const SizedBox(height: 8),
                    Text("Error loading address list: ${profileProvider.error}", textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text("Try Again"),
                        onPressed: () {
                          if (profileProvider.userProfile != null) {
                            profileProvider.loadAddresses(profileProvider.userProfile!.userId);
                          }
                        }),
                  ],
                ),
              ),
            );
          }
          if (profileProvider.addresses.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.map_outlined, size: 60, color: theme.iconTheme.color?.withOpacity(0.5)),
                    const SizedBox(height: 16),
                    Text('You have no addresses yet.', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text('Add a new address for more convenient delivery.', style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text("Add New Address"),
                      onPressed: () => _navigateToAddEditAddressScreen(),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12.0),
            itemCount: profileProvider.addresses.length,
            itemBuilder: (ctx, index) {
              final address = profileProvider.addresses[index];
              return Card(
                elevation: 1.5,
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      title: Text(
                        address.recipientName,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(address.streetAddress, style: theme.textTheme.bodyMedium),
                          Text("${address.ward}, ${address.district}, ${address.city}", style: theme.textTheme.bodyMedium),
                          Text("Phone: ${address.phone}", style: theme.textTheme.bodyMedium),
                          if (address.label != null && address.label!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Chip(
                                label: Text(address.label!, style: TextStyle(fontSize: 10, color: theme.colorScheme.primary)),
                                backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                            ),
                        ],
                      ),
                      trailing: address.isDefault
                          ? Chip(
                        label: const Text('Default'),
                        backgroundColor: theme.colorScheme.primaryContainer.withOpacity(0.5),
                        labelStyle: TextStyle(fontSize: 10, color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.w500),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                        visualDensity: VisualDensity.compact,
                      )
                          : null,
                    ),
                    Divider(height: 1, thickness: 0.5, color: theme.dividerColor.withOpacity(0.5)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!address.isDefault)
                            TextButton(
                              onPressed: () => _setAsDefault(context, profileProvider, address),
                              child: Text('Set as Default', style: TextStyle(fontSize: 12, color: theme.colorScheme.primary)),
                            ),
                          IconButton(
                            icon: Icon(Icons.edit_outlined, size: 20, color: theme.iconTheme.color?.withOpacity(0.8)),
                            tooltip: "Edit",
                            onPressed: () => _navigateToAddEditAddressScreen(addressToEdit: address),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_outline, size: 20, color: theme.colorScheme.error.withOpacity(0.8)),
                            tooltip: "Delete",
                            onPressed: () => _deleteAddress(context, profileProvider, address),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
            separatorBuilder: (context, index) => const SizedBox(height: 0), // Card already has margin
          );
        },
      ),
    );
  }
}