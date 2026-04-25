import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../domain/app_models.dart';
import '../services/demo_seed.dart';

const Uuid _uuid = Uuid();

class AppController extends ChangeNotifier {
  AppController() {
    final DemoDataset seed = DemoSeed.build();
    _users = List<AppUser>.from(seed.users);
    _properties = List<PropertyRecord>.from(seed.properties);
    _cases = List<LeaseHolderCase>.from(seed.cases);
    _documents = List<CaseDocument>.from(seed.documents);
    _reviewDecisions = List<ReviewDecisionRecord>.from(seed.decisions);
    _auditEvents = List<AuditEventRecord>.from(seed.auditEvents);
  }

  late List<AppUser> _users;
  late List<PropertyRecord> _properties;
  late List<LeaseHolderCase> _cases;
  late List<CaseDocument> _documents;
  late List<ReviewDecisionRecord> _reviewDecisions;
  late List<AuditEventRecord> _auditEvents;
  AppUser? _sessionUser;

  AppUser? get sessionUser => _sessionUser;

  bool get isAuthenticated => _sessionUser != null;

  List<PropertyRecord> get visibleProperties {
    final AppUser? user = _sessionUser;
    if (user == null) {
      return const <PropertyRecord>[];
    }
    if (user.role == UserRole.landlord) {
      return _properties.where((PropertyRecord item) => item.landlordId == user.id).toList();
    }
    final Set<String> propertyIds = _cases
        .where((LeaseHolderCase item) => item.tenantId == user.id)
        .map((LeaseHolderCase item) => item.propertyId)
        .toSet();
    return _properties.where((PropertyRecord item) => propertyIds.contains(item.id)).toList();
  }

  List<LeaseHolderCase> get visibleCases {
    final AppUser? user = _sessionUser;
    if (user == null) {
      return const <LeaseHolderCase>[];
    }
    if (user.role == UserRole.landlord) {
      return _cases.where((LeaseHolderCase item) => item.landlordId == user.id).toList()
        ..sort((LeaseHolderCase a, LeaseHolderCase b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return _cases.where((LeaseHolderCase item) => item.tenantId == user.id).toList()
      ..sort((LeaseHolderCase a, LeaseHolderCase b) => b.updatedAt.compareTo(a.updatedAt));
  }

  List<CaseDocument> documentsForCase(String caseId) {
    return _documents
        .where((CaseDocument item) => item.caseId == caseId && !item.softDeleted)
        .toList()
      ..sort((CaseDocument a, CaseDocument b) => b.uploadedAt.compareTo(a.uploadedAt));
  }

  List<ReviewDecisionRecord> decisionsForCase(String caseId) {
    return _reviewDecisions
        .where((ReviewDecisionRecord item) => item.caseId == caseId)
        .toList()
      ..sort((ReviewDecisionRecord a, ReviewDecisionRecord b) => b.createdAt.compareTo(a.createdAt));
  }

  List<AuditEventRecord> auditForCase(String caseId) {
    return _auditEvents
        .where((AuditEventRecord item) => item.caseId == caseId)
        .toList()
      ..sort((AuditEventRecord a, AuditEventRecord b) => b.occurredAt.compareTo(a.occurredAt));
  }

  List<AppUser> get tenants {
    return _users.where((AppUser user) => user.role == UserRole.tenant).toList();
  }

  Future<void> signInDemo(UserRole role) async {
    _sessionUser = _users.firstWhere((AppUser user) => user.role == role);
    notifyListeners();
  }

  Future<void> signInByEmail(String email) async {
    _sessionUser = _users.firstWhere((AppUser user) => user.email == email);
    notifyListeners();
  }

  Future<void> registerDemo({
    required String displayName,
    required String email,
    required UserRole role,
    required RegionCode region,
  }) async {
    final AppUser user = AppUser(
      id: _uuid.v4(),
      email: email,
      displayName: displayName,
      role: role,
      region: region,
      isVerified: false,
    );
    _users = <AppUser>[..._users, user];
    _sessionUser = user;
    notifyListeners();
  }

  Future<void> signOut() async {
    _sessionUser = null;
    notifyListeners();
  }

  Future<void> createProperty({
    required String name,
    required String address,
    required String unitLabel,
    required RegionCode region,
  }) async {
    final AppUser? user = _sessionUser;
    if (user == null || user.role != UserRole.landlord) {
      return;
    }
    _properties = <PropertyRecord>[
      PropertyRecord(
        id: _uuid.v4(),
        landlordId: user.id,
        name: name,
        address: address,
        unitLabel: unitLabel,
        region: region,
      ),
      ..._properties,
    ];
    notifyListeners();
  }

  Future<void> createCase({
    required PropertyRecord property,
    required String tenantName,
    required String tenantEmail,
    required RegionCode region,
  }) async {
    final AppUser? user = _sessionUser;
    if (user == null || user.role != UserRole.landlord) {
      return;
    }

    AppUser tenant = _users.firstWhere(
      (AppUser item) => item.email == tenantEmail,
      orElse: () {
        final AppUser created = AppUser(
          id: _uuid.v4(),
          email: tenantEmail,
          displayName: tenantName,
          role: UserRole.tenant,
          region: region,
          isVerified: false,
        );
        _users = <AppUser>[..._users, created];
        return created;
      },
    );

    final LeaseHolderCase leaseCase = LeaseHolderCase(
      id: _uuid.v4(),
      propertyId: property.id,
      landlordId: user.id,
      tenantId: tenant.id,
      tenantName: tenant.displayName,
      status: CaseStatus.draft,
      submittedAt: null,
      updatedAt: DateTime.now(),
      requiredDocumentTypes: const <DocumentType>[
        DocumentType.leaseAgreement,
        DocumentType.governmentId,
        DocumentType.proofOfAddress,
      ],
      notes: 'Upload the requested lease holder documents.',
    );

    _cases = <LeaseHolderCase>[leaseCase, ..._cases];
    _recordAudit(
      actorId: user.id,
      subjectUserId: tenant.id,
      propertyId: property.id,
      caseId: leaseCase.id,
      action: 'case_created',
      details: <String, String>{'tenantEmail': tenant.email},
    );
    notifyListeners();
  }

  Future<void> uploadDocument({
    required String caseId,
    required DocumentType type,
    required String fileName,
  }) async {
    final AppUser? user = _sessionUser;
    final LeaseHolderCase leaseCase = _cases.firstWhere((LeaseHolderCase item) => item.id == caseId);
    if (user == null || user.id != leaseCase.tenantId) {
      return;
    }
    if (!(leaseCase.status == CaseStatus.draft || leaseCase.status == CaseStatus.changesRequested)) {
      return;
    }

    _documents = <CaseDocument>[
      CaseDocument(
        id: _uuid.v4(),
        caseId: leaseCase.id,
        propertyId: leaseCase.propertyId,
        tenantId: leaseCase.tenantId,
        type: type,
        fileName: fileName,
        storagePath: 'cases/${leaseCase.id}/${leaseCase.tenantId}/$fileName',
        uploadedAt: DateTime.now(),
        metadata: const <String, String>{'source': 'manual_upload'},
        softDeleted: false,
      ),
      ..._documents,
    ];

    _touchCase(leaseCase.id);
    _recordAudit(
      actorId: user.id,
      subjectUserId: user.id,
      propertyId: leaseCase.propertyId,
      caseId: leaseCase.id,
      action: 'document_uploaded',
      details: <String, String>{'fileName': fileName, 'type': type.name},
    );
    notifyListeners();
  }

  Future<void> submitCase(String caseId) async {
    final AppUser? user = _sessionUser;
    final LeaseHolderCase leaseCase = _cases.firstWhere((LeaseHolderCase item) => item.id == caseId);
    if (user == null || user.id != leaseCase.tenantId) {
      return;
    }
    final Set<DocumentType> providedTypes =
        documentsForCase(caseId).map((CaseDocument item) => item.type).toSet();
    if (!leaseCase.requiredDocumentTypes.every(providedTypes.contains)) {
      return;
    }
    if (!(leaseCase.status == CaseStatus.draft || leaseCase.status == CaseStatus.changesRequested)) {
      return;
    }

    _replaceCase(
      leaseCase.copyWith(
        status: CaseStatus.submitted,
        submittedAt: () => DateTime.now(),
        updatedAt: DateTime.now(),
        notes: 'Submission received and ready for landlord review.',
      ),
    );
    _recordAudit(
      actorId: user.id,
      subjectUserId: user.id,
      propertyId: leaseCase.propertyId,
      caseId: leaseCase.id,
      action: 'case_submitted',
      details: const <String, String>{'status': 'submitted'},
    );
    notifyListeners();
  }

  Future<void> startReview(String caseId) async {
    final AppUser? user = _sessionUser;
    final LeaseHolderCase leaseCase = _cases.firstWhere((LeaseHolderCase item) => item.id == caseId);
    if (user == null || user.id != leaseCase.landlordId) {
      return;
    }
    if (leaseCase.status != CaseStatus.submitted) {
      return;
    }

    _replaceCase(
      leaseCase.copyWith(
        status: CaseStatus.underReview,
        updatedAt: DateTime.now(),
        notes: 'Case is currently being reviewed.',
      ),
    );
    _recordAudit(
      actorId: user.id,
      subjectUserId: leaseCase.tenantId,
      propertyId: leaseCase.propertyId,
      caseId: caseId,
      action: 'review_started',
      details: const <String, String>{'status': 'under_review'},
    );
    notifyListeners();
  }

  Future<void> makeDecision({
    required String caseId,
    required ReviewOutcome outcome,
    required String notes,
  }) async {
    final AppUser? user = _sessionUser;
    final LeaseHolderCase leaseCase = _cases.firstWhere((LeaseHolderCase item) => item.id == caseId);
    if (user == null || user.id != leaseCase.landlordId) {
      return;
    }
    if (leaseCase.status != CaseStatus.submitted && leaseCase.status != CaseStatus.underReview) {
      return;
    }

    final CaseStatus nextStatus = switch (outcome) {
      ReviewOutcome.approved => CaseStatus.approved,
      ReviewOutcome.changesRequested => CaseStatus.changesRequested,
      ReviewOutcome.rejected => CaseStatus.rejected,
    };

    _reviewDecisions = <ReviewDecisionRecord>[
      ReviewDecisionRecord(
        id: _uuid.v4(),
        caseId: caseId,
        propertyId: leaseCase.propertyId,
        tenantId: leaseCase.tenantId,
        reviewerId: user.id,
        outcome: outcome,
        notes: notes,
        createdAt: DateTime.now(),
      ),
      ..._reviewDecisions,
    ];

    _replaceCase(
      leaseCase.copyWith(
        status: nextStatus,
        updatedAt: DateTime.now(),
        notes: notes,
      ),
    );

    _users = _users
        .map((AppUser item) => item.id == leaseCase.tenantId && outcome == ReviewOutcome.approved
            ? item.copyWith(isVerified: true)
            : item)
        .toList();

    _recordAudit(
      actorId: user.id,
      subjectUserId: leaseCase.tenantId,
      propertyId: leaseCase.propertyId,
      caseId: caseId,
      action: 'review_decision',
      details: <String, String>{'outcome': outcome.name},
    );
    notifyListeners();
  }

  void _replaceCase(LeaseHolderCase updatedCase) {
    _cases = _cases
        .map((LeaseHolderCase item) => item.id == updatedCase.id ? updatedCase : item)
        .toList();
  }

  void _touchCase(String caseId) {
    final LeaseHolderCase current = _cases.firstWhere((LeaseHolderCase item) => item.id == caseId);
    _replaceCase(current.copyWith(updatedAt: DateTime.now()));
  }

  void _recordAudit({
    required String actorId,
    required String subjectUserId,
    required String propertyId,
    required String caseId,
    required String action,
    required Map<String, String> details,
  }) {
    _auditEvents = <AuditEventRecord>[
      AuditEventRecord(
        id: _uuid.v4(),
        actorId: actorId,
        subjectUserId: subjectUserId,
        propertyId: propertyId,
        caseId: caseId,
        action: action,
        occurredAt: DateTime.now(),
        details: details,
      ),
      ..._auditEvents,
    ];
  }
}
