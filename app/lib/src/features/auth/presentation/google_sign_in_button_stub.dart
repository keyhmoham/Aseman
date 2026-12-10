import 'package:flutter/material.dart';
import '../../../core/l10n/l10n.dart';

Widget buildGoogleSignInButton({
  required bool ready,
  required bool busy,
  required VoidCallback onPressed,
}) =>
    SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: ready && !busy ? onPressed : null,
        icon: const Icon(Icons.g_mobiledata_rounded),
        label: Text(appL10n.continueWithGoogle),
      ),
    );
