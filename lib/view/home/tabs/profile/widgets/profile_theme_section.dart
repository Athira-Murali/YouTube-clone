import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../theme/theme_controller.dart';

class ProfileThemeSection extends StatelessWidget {
  const ProfileThemeSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeController>(
      builder: (context, controller, _) {
        final mode = controller.value;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme management',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    // ButtonSegment(
                    //   value: ThemeMode.system,
                    //   icon: Icon(Icons.brightness_auto_rounded),
                    //   label: Text('System'),
                    // ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_rounded),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_rounded),
                      label: Text('Dark'),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    controller.setThemeMode(selection.first);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
