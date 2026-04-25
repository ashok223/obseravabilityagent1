import 'package:flutter/foundation.dart';

enum UserRole { landlord, tenant }

enum CaseStatus {
  draft,
  submitted,
  underReview,
  approved,
  changesRequested,
  rejected,
}

enum DocumentType { leaseAgreement, governmentId, proofOfAddress, supporting }

enum ReviewOutcome { approved, changesRequested, rejected }

enum RegionCode { global, us, eu, uk, inRegion, ae, au }

@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.region,
    required this.isVerified,
  });

  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final RegionCode region;
  final bool isVerified;

  AppUser copyWith({
    String? id,
    String? email,
    String? displayName,
    UserRole? role,
    RegionCode? region,
    bool? isVerified,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      region: region ?? this.region,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}

@immutable
class PropertyRecord {
  const PropertyRecord({
    required this.id,
    required this.landlordId,
    required this.name,
    required this.address,
    required this.unitLabel,
    required this.region,
  });

  final String id;
  final String landlordId;
  final String name;
  final String address;
  final String unitLabel;
  final RegionCode region;
}

@immutable
class LeaseHolderCase {
  const LeaseHolderCase({
    required this.id,
    required this.propertyId,
    required this.landlordId,
    required this.tenantId,
    required this.tenantName,
    required this.status,
    required this.submittedAt,
    required this.updatedAt,
    required this.requiredDocumentTypes,
    required this.notes,
  });

  final String id;
  final String propertyId;
  final String landlordId;
  final String tenantId;
  final String tenantName;
  final CaseStatus status;
  final DateTime? submittedAt;
  final DateTime updatedAt;
  final List<DocumentType> requiredDocumentTypes;
  final String notes;

  LeaseHolderCase copyWith({
    String? id,
    String? propertyId,
    String? landlordId,
    String? tenantId,
    String? tenantName,
    CaseStatus? status,
    ValueGetter<DateTime?>? submittedAt,
    DateTime? updatedAt,
    List<DocumentType>? requiredDocumentTypes,
    String? notes,
  }) {
    return LeaseHolderCase(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      landlordId: landlordId ?? this.landlordId,
      tenantId: tenantId ?? this.tenantId,
      tenantName: tenantName ?? this.tenantName,
      status: status ?? this.status,
      submittedAt: submittedAt != null ? submittedAt() : this.submittedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      requiredDocumentTypes: requiredDocumentTypes ?? this.requiredDocumentTypes,
      notes: notes ?? this.notes,
    );
  }
}

@immutable
class CaseDocument {
  const CaseDocument({
    required this.id,
    required this.caseId,
    required this.propertyId,
    required this.tenantId,
    required this.type,
    required this.fileName,
    required this.storagePath,
    required this.uploadedAt,
    required this.metadata,
    required this.softDeleted,
  });

  final String id;
  final String caseId;
  final String propertyId;
  final String tenantId;
  final DocumentType type;
  final String fileName;
  final String storagePath;
  final DateTime uploadedAt;
  final Map<String, String> metadata;
  final bool softDeleted;
}

@immutable
class ReviewDecisionRecord {
  const ReviewDecisionRecord({
    required this.id,
    required this.caseId,
    required this.propertyId,
    required this.tenantId,
    required this.reviewerId,
    required this.outcome,
    required this.notes,
    required this.createdAt,
  });

  final String id;
  final String caseId;
  final String propertyId;
  final String tenantId;
  final String reviewerId;
  final ReviewOutcome outcome;
  final String notes;
  final DateTime createdAt;
}

@immutable
class AuditEventRecord {
  const AuditEventRecord({
    required this.id,
    required this.actorId,
    required this.subjectUserId,
    required this.propertyId,
    required this.caseId,
    required this.action,
    required this.occurredAt,
    required this.details,
  });

  final String id;
  final String actorId;
  final String subjectUserId;
  final String propertyId;
  final String caseId;
  final String action;
  final DateTime occurredAt;
  final Map<String, String> details;
}

