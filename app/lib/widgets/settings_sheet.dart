import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../services/app_settings_store.dart';
import '../theme/app_theme.dart';
import 'app_settings_scope.dart';

/// "அமைப்புகள்" bottom sheet: reader text size, dark mode and the text-only
/// data saver mode. Changes apply immediately and are stored on the device.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, this.controller});

  /// Injectable controller (tests). Defaults to the app-wide scope.
  final AppSettingsController? controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  AppSettingsController? _controller;
  AppSettingsController? _ownedController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final controller =
        widget.controller ?? AppSettingsScope.maybeControllerOf(context) ?? AppSettingsController();
    if (widget.controller == null && AppSettingsScope.maybeControllerOf(context) == null) {
      _ownedController = controller;
    }
    _controller = controller..addListener(_onSettingsChanged);
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_onSettingsChanged);
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    final settings = controller.value;
    final ink = AppTheme.inkOf(context);
    final muted = AppTheme.mutedOf(context);
    final accent = AppTheme.accentOf(context);
    final borderColor = AppTheme.borderOf(context);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoftOf(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.tune_rounded, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'அமைப்புகள்',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'உங்களுக்கு வசதியாக வாசிக்க',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: 'மூடு',
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionTitle(title: 'எழுத்து அளவு', icon: Icons.format_size_rounded),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < AppSettings.textScaleChoices.length; i++)
                        _buildScaleChip(
                          context,
                          label: AppSettings.textScaleLabels[i],
                          selected: settings.textScale == AppSettings.textScaleChoices[i],
                          onSelected: () => controller.setTextScale(AppSettings.textScaleChoices[i]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: borderColor),
                  const SizedBox(height: 10),
                  Text(
                    'இது ஒரு மாதிரி செய்தி வரி — உங்களுக்கு வசதியான அளவைத் தேர்ந்தெடுக்கவும்.',
                    style: TextStyle(fontSize: 14, height: 1.6, color: AppTheme.bodyOf(context)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SectionTitle(title: 'தோற்றம்', icon: Icons.palette_outlined),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                value: settings.darkMode,
                onChanged: controller.setDarkMode,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                secondary: Icon(Icons.dark_mode_rounded, color: accent),
                title: Text(
                  'இருள் பயன்முறை',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: ink),
                ),
                subtitle: const Text('இருண்ட பின்னணியில் வாசிக்க'),
              ),
            ),
            const SizedBox(height: 18),
            _SectionTitle(title: 'டேட்டா சேவர்', icon: Icons.data_saver_on_rounded),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.surfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                value: settings.dataSaver,
                onChanged: controller.setDataSaver,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                secondary: Icon(Icons.data_saver_on_rounded, color: accent),
                title: Text(
                  'உரை மட்டும் முறை',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: ink),
                ),
                subtitle: const Text('செய்திப் படங்களை ஏற்றாமல் டேட்டாவைச் சேமிக்க'),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'அமைப்புகள் இந்தச் சாதனத்தில் மட்டும் சேமிக்கப்படும்.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScaleChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    final ink = AppTheme.inkOf(context);
    return Semantics(
      button: true,
      selected: selected,
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        showCheckmark: false,
        selectedColor: AppTheme.tvkRed,
        backgroundColor: AppTheme.raisedSurfaceOf(context),
        surfaceTintColor: Colors.transparent,
        side: BorderSide(
          color: selected ? AppTheme.tvkYellow : AppTheme.borderOf(context),
          width: selected ? 1.8 : 1,
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        labelStyle: TextStyle(
          fontSize: 13.5,
          height: 1.25,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? Colors.white : ink,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: AppTheme.accentOf(context)),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.inkOf(context),
          ),
        ),
      ],
    );
  }
}
