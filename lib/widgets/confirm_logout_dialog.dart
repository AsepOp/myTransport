import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/transit_provider.dart';
import '../screens/login_screen.dart';

/// Shared confirmation dialog protecting logout across both Drawer and Profile.
Future<void> confirmAndSignOut(BuildContext context) async {
  // Capture root navigator and providers before any async gap or drawer pop.
  final navigator = Navigator.of(context, rootNavigator: true);
  final transit = context.read<TransitProvider>();
  final auth = context.read<AuthProvider>();

  final confirmed = await showDialog<bool>(
    context: navigator.context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out of myTransport?'),
      content: const Text(
        'You will need to sign in again to save favorite routes or submit reports.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 40),
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Logout'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;
  transit.handleSignOut();
  await auth.signOut();
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    (_) => false,
  );
}
