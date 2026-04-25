import '../domain/app_models.dart';

abstract interface class AuthService {
  Future<AppUser?> signIn({
    required String email,
    required String password,
    required UserRole preferredRole,
  });

  Future<AppUser> register({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
    required RegionCode region,
  });

  Future<void> signOut();
}

abstract interface class VerificationRepository {
  List<AppUser> users();

  List<PropertyRecord> properties();

  List<LeaseHolderCase> cases();

  List<CaseDocument> documents();

  List<ReviewDecisionRecord> reviewDecisions();

  List<AuditEventRecord> auditEvents();

  Future<void> saveUser(AppUser user);

  Future<void> saveProperty(PropertyRecord property);

  Future<void> saveCase(LeaseHolderCase leaseCase);

  Future<void> saveDocument(CaseDocument document);

  Future<void> saveReviewDecision(ReviewDecisionRecord decision);

  Future<void> saveAuditEvent(AuditEventRecord event);
}

abstract interface class StorageService {
  Future<String> uploadDocument({
    required String caseId,
    required String fileName,
  });
}

abstract interface class NotificationService {
  Future<void> notifySubmission(LeaseHolderCase leaseCase);

  Future<void> notifyDecision(LeaseHolderCase leaseCase, ReviewOutcome outcome);
}

abstract interface class AuditService {
  Future<void> record(AuditEventRecord event);
}
