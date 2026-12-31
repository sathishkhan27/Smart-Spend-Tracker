import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';

/// What the user chose in the export sheet.
typedef ExportChoice = ({bool pdf, bool download});

/// Export sheet for a report: pick PDF or Excel, then Download (saved to the
/// phone, with progress in the notification bar) or Share (the usual share
/// sheet). Returns null when dismissed.
Future<ExportChoice?> showExportSheet(BuildContext context, {required String period}) => showModalBottomSheet<ExportChoice>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExportSheet(period: period),
    );

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.period});
  final String period;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  bool _pdf = true;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: dark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 12, 12, 18),
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 6),
              Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.description_rounded, color: Colors.white, size: 21),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Export report', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.3, height: 1.2)),
                    Text(widget.period,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.mint, fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.4)),
                  ]),
                ),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white70), tooltip: 'Close'),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Format', style: context.text.labelLarge?.copyWith(color: context.secondaryText, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(children: [
                _FormatCard(
                  selected: _pdf,
                  icon: Icons.picture_as_pdf_rounded,
                  color: const Color(0xFFD92D20),
                  title: 'PDF',
                  subtitle: 'Summary to read or print',
                  onTap: () => setState(() => _pdf = true),
                ),
                const SizedBox(width: 10),
                _FormatCard(
                  selected: !_pdf,
                  icon: Icons.grid_on_rounded,
                  color: const Color(0xFF067647),
                  title: 'Excel',
                  subtitle: 'All rows, for your own sums',
                  onTap: () => setState(() => _pdf = false),
                ),
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context, (pdf: _pdf, download: false)),
                    icon: const Icon(Icons.ios_share_rounded, size: 19),
                    label: const Text('Share'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context, (pdf: _pdf, download: true)),
                    icon: const Icon(Icons.download_rounded, size: 20),
                    label: const Text('Download'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Download saves to Downloads/SmartSpend on this phone.',
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall?.copyWith(color: context.secondaryText),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _FormatCard extends StatelessWidget {
  const _FormatCard({required this.selected, required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});
  final bool selected;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: dark ? 0.22 : 0.08) : (dark ? Colors.white.withValues(alpha: 0.06) : const Color(0xFFF6F8FD)),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: selected ? color : (dark ? Colors.white12 : const Color(0xFFE6EBF5)), width: selected ? 1.6 : 1),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: color.withValues(alpha: dark ? 0.3 : 0.14), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
                Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, color: selected ? color : context.secondaryText.withValues(alpha: 0.5), size: 20),
              ]),
              const SizedBox(height: 10),
              Text(title, style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text(subtitle, style: context.text.bodySmall?.copyWith(color: context.secondaryText)),
            ]),
          ),
        ),
      ),
    );
  }
}
