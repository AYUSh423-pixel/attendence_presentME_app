import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/geo_utils.dart';
import '../models/proof_record.dart';
import '../models/timetable_slot.dart';

class ProofScreen extends StatefulWidget {
  const ProofScreen({super.key, required this.record});

  final ProofRecord record;

  @override
  State<ProofScreen> createState() => _ProofScreenState();
}

class _ProofScreenState extends State<ProofScreen> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  String _buildShareText(ProofRecord r) {
    final timeRange =
        '${TimetableSlot.formatMinutes(r.slotStartMinutes)}–'
        '${TimetableSlot.formatMinutes(r.slotEndMinutes)}';
    final statusLine = r.hasGpsProof
        ? 'GPS-verified at campus (${r.zoneName ?? 'Campus'})'
        : r.source == ProofSource.manual
            ? 'MANUAL entry (no GPS proof)'
            : r.status.label;
    final dist = r.distanceFromZoneMeters != null
        ? '${r.distanceFromZoneMeters!.round()} m from zone centre'
        : 'N/A';
    final acc = r.accuracyMeters != null
        ? '±${r.accuracyMeters!.round()} m'
        : 'N/A';

    return 'PresentMe Attendance Proof\n'
        'Subject: ${r.subjectName}\n'
        'Date: ${r.dateKey}\n'
        'Slot: $timeRange\n'
        'Verification: $statusLine\n'
        'Distance: $dist (accuracy $acc)\n'
        'Source: ${r.source.label}\n'
        'Time on campus: ${r.minutesOnCampus} min\n'
        'Proof code (SHA-256): ${r.proofCode}';
  }

  Future<void> _shareText() async {
    await SharePlus.instance.share(
      ShareParams(text: _buildShareText(widget.record)),
    );
  }

  Future<void> _shareImage() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      await SharePlus.instance.share(
        ShareParams(
          text: _buildShareText(widget.record),
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'presentme_proof_${widget.record.dateKey}.png',
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    final theme = Theme.of(context);
    final timeRange =
        '${TimetableSlot.formatMinutes(r.slotStartMinutes)} – '
        '${TimetableSlot.formatMinutes(r.slotEndMinutes)}';

    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Proof')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          RepaintBoundary(
            key: _cardKey,
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          r.hasGpsProof
                              ? Icons.verified
                              : r.source == ProofSource.manual
                                  ? Icons.edit_note
                                  : Icons.info_outline,
                          color: r.hasGpsProof
                              ? Colors.green
                              : theme.colorScheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            r.hasGpsProof
                                ? 'GPS-verified at campus'
                                : r.source == ProofSource.manual
                                    ? 'MANUAL (No GPS proof)'
                                    : r.status.label,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: r.hasGpsProof ? Colors.green : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Text(
                      r.subjectName,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(label: 'Date', value: r.dateKey),
                    _InfoRow(label: 'Slot', value: timeRange),
                    _InfoRow(label: 'Source', value: r.source.label),
                    if (r.zoneName != null)
                      _InfoRow(label: 'Campus Zone', value: r.zoneName!),
                    if (r.distanceFromZoneMeters != null)
                      _InfoRow(
                        label: 'Distance from centre',
                        value: '${r.distanceFromZoneMeters!.round()} m',
                      ),
                    if (r.accuracyMeters != null)
                      _InfoRow(
                        label: 'GPS Accuracy',
                        value: '±${r.accuracyMeters!.round()} m',
                      ),
                    _InfoRow(
                      label: 'Mocked GPS',
                      value: r.isMocked ? 'YES (Rejected)' : 'No',
                    ),
                    _InfoRow(
                      label: 'Minutes on campus',
                      value: '${r.minutesOnCampus} min',
                    ),
                    const Divider(height: 24),
                    Text(
                      'SHA-256 Proof Code',
                      style: theme.textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      r.proofCode,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (r.lat != null && r.lng != null) ...[
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                googleMapsUri(r.lat!, r.lng!),
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.map_outlined),
              label: const Text('View Location on Google Maps'),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _sharing ? null : _shareImage,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(_sharing ? 'Rendering...' : 'Share Card Image'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _shareText,
                  icon: const Icon(Icons.text_snippet_outlined),
                  label: const Text('Share Text'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
