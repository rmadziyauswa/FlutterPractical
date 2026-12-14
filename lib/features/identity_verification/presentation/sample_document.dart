import 'package:flutter/material.dart';

import '../../../core/models/verification_models.dart';
import '../../../core/theme/app_spacing.dart';

class SampleDocumentArt extends StatelessWidget {
  const SampleDocumentArt({
    super.key,
    required this.type,
    required this.country,
    this.side = 'Front',
  });

  final DocumentType type;
  final String country;
  final String side;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: type.frameAspect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          gradient: const LinearGradient(
            colors: [Color(0xFF2A2158), Color(0xFF12182B)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DEMO / NOT VALID',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: const Color(0xFFF59E0B),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Text(
                country,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                '${type.label} · $side',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Alex Morgan',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              Text(
                type.maskedIdentifier,
                style: const TextStyle(color: Colors.white70),
              ),
              const Spacer(),
              const Text(
                'Sample artwork. Not a government document.',
                style: TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
