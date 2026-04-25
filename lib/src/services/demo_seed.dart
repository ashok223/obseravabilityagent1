import 'package:uuid/uuid.dart';

import '../domain/app_models.dart';

const Uuid uuid = Uuid();

class DemoSeed {
  const DemoSeed._();

  static DemoDataset build() {
    final AppUser landlord = AppUser(
      id: 'landlord-1',
      email: 'owner@harbor.example',
      displayName: 'Harbor Estates',
      role: UserRole.landlord,
      region: RegionCode.global,
      isVerified: true,
    );

    final AppUser tenant = AppUser(
      id: 'tenant-1',
      email: 'alex.tenant@example.com',
      displayName: 'Alex Tenant',
      role: UserRole.tenant,
      region: RegionCode.global,
      isVerified: false,
    );

    final PropertyRecord property = PropertyRecord(
      id: 'property-1',
      landlordId: landlord.id,
      name: 'Harbor View Residences',
      address: '17 Marina Road, Lisbon',
      unitLabel: 'Unit 4B',
      region: RegionCode.eu,
    );

    final LeaseHolderCase leaseCase = LeaseHolderCase(
      id: 'case-1',
      propertyId: property.id,
      landlordId: landlord.id,
      tenantId: tenant.id,
      tenantName: tenant.displayName,
      status: CaseStatus.changesRequested,
      submittedAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now().subtract(const Duration(hours: 6)),
      requiredDocumentTypes: const [
        DocumentType.leaseAgreement,
        DocumentType.governmentId,
        DocumentType.proofOfAddress,
      ],
      notes: 'Please resubmit a higher-quality proof of address.',
    );

    final List<CaseDocument> documents = <CaseDocument>[
      CaseDocument(
        id: 'doc-1',
        caseId: leaseCase.id,
        propertyId: property.id,
        tenantId: tenant.id,
        type: DocumentType.leaseAgreement,
        fileName: 'signed-lease.pdf',
        storagePath: 'cases/${leaseCase.id}/${tenant.id}/signed-lease.pdf',
        uploadedAt: DateTime.now().subtract(const Duration(days: 2)),
        metadata: const {'status': 'accepted'},
        softDeleted: false,
      ),
      CaseDocument(
        id: 'doc-2',
        caseId: leaseCase.id,
        propertyId: property.id,
        tenantId: tenant.id,
        type: DocumentType.governmentId,
        fileName: 'passport-front.jpg',
        storagePath: 'cases/${leaseCase.id}/${tenant.id}/passport-front.jpg',
        uploadedAt: DateTime.now().subtract(const Duration(days: 2)),
        metadata: const {'status': 'accepted'},
        softDeleted: false,
      ),
    ];

    final List<ReviewDecisionRecord> decisions = <ReviewDecisionRecord>[
      ReviewDecisionRecord(
        id: 'decision-1',
        caseId: leaseCase.id,
        propertyId: property.id,
        tenantId: tenant.id,
        reviewerId: landlord.id,
        outcome: ReviewOutcome.changesRequested,
        notes: 'Proof of address was cropped. Please upload a full-page scan.',
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
    ];

    final List<AuditEventRecord> events = <AuditEventRecord>[
      AuditEventRecord(
        id: 'audit-1',
        actorId: tenant.id,
        subjectUserId: tenant.id,
        propertyId: property.id,
        caseId: leaseCase.id,
        action: 'case_submitted',
        occurredAt: DateTime.now().subtract(const Duration(days: 2)),
        details: const {'status': 'submitted'},
      ),
      AuditEventRecord(
        id: 'audit-2',
        actorId: landlord.id,
        subjectUserId: tenant.id,
        propertyId: property.id,
        caseId: leaseCase.id,
        action: 'review_decision',
        occurredAt: DateTime.now().subtract(const Duration(hours: 6)),
        details: const {'outcome': 'changes_requested'},
      ),
    ];

    return DemoDataset(
      users: <AppUser>[landlord, tenant],
      properties: <PropertyRecord>[property],
      cases: <LeaseHolderCase>[leaseCase],
      documents: documents,
      decisions: decisions,
      auditEvents: events,
    );
  }
}

class DemoDataset {
  const DemoDataset({
    required this.users,
    required this.properties,
    required this.cases,
    required this.documents,
    required this.decisions,
    required this.auditEvents,
  });

  final List<AppUser> users;
  final List<PropertyRecord> properties;
  final List<LeaseHolderCase> cases;
  final List<CaseDocument> documents;
  final List<ReviewDecisionRecord> decisions;
  final List<AuditEventRecord> auditEvents;
}
