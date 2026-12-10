import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/proof_record.dart';

const String genesisHash = 'GENESIS';

class ChainVerificationResult {
  const ChainVerificationResult({
    required this.isValid,
    required this.checkedCount,
    this.brokenRecordId,
    this.reason,
  });

  final bool isValid;
  final int checkedCount;
  final String? brokenRecordId;
  final String? reason;
}

/// Computes the deterministic SHA-256 hex digest for a [ProofRecord].
///
/// `portalStatus` is excluded because it records what the university portal
/// shows rather than the student's own presence evidence.
String computeProofHash(ProofRecord record) {
  final canonical = [
    record.id,
    record.dateKey,
    record.slotId,
    record.subjectId,
    record.subjectName,
    record.slotStartMinutes.toString(),
    record.slotEndMinutes.toString(),
    record.timestamp.toUtc().toIso8601String(),
    record.lat?.toStringAsFixed(6) ?? '',
    record.lng?.toStringAsFixed(6) ?? '',
    record.accuracyMeters?.toStringAsFixed(2) ?? '',
    record.distanceFromZoneMeters?.toStringAsFixed(2) ?? '',
    record.zoneName ?? '',
    record.source.name,
    record.isMocked.toString(),
    record.minutesOnCampus.toString(),
    record.status.name,
    record.previousHash,
  ].join('|');

  return sha256.convert(utf8.encode(canonical)).toString();
}

/// Verifies that [records] (ordered chronologically) form an unbroken SHA-256
/// hash chain starting from [genesisHash].
ChainVerificationResult verifyHashChain(List<ProofRecord> records) {
  if (records.isEmpty) {
    return const ChainVerificationResult(isValid: true, checkedCount: 0);
  }

  var expectedPrev = genesisHash;
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    if (record.previousHash != expectedPrev) {
      return ChainVerificationResult(
        isValid: false,
        checkedCount: i + 1,
        brokenRecordId: record.id,
        reason: 'Broken link at ${record.dateKey} (${record.subjectName}): '
            'previousHash mismatch.',
      );
    }
    final expectedHash = computeProofHash(record);
    if (record.proofCode != expectedHash) {
      return ChainVerificationResult(
        isValid: false,
        checkedCount: i + 1,
        brokenRecordId: record.id,
        reason: 'Tampered record at ${record.dateKey} (${record.subjectName}): '
            'SHA-256 digest mismatch.',
      );
    }
    expectedPrev = record.proofCode;
  }

  return ChainVerificationResult(
    isValid: true,
    checkedCount: records.length,
  );
}
