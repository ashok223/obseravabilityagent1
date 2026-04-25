import 'package:flutter_test/flutter_test.dart';
import 'package:lease_holder_verification/src/app/app_controller.dart';
import 'package:lease_holder_verification/src/domain/app_models.dart';

void main() {
  group('AppController workflow', () {
    test('tenant can upload required documents and submit a case', () async {
      final AppController controller = AppController();
      await controller.signInDemo(UserRole.tenant);

      final LeaseHolderCase initialCase = controller.visibleCases.first;
      await controller.uploadDocument(
        caseId: initialCase.id,
        type: DocumentType.proofOfAddress,
        fileName: 'utility-bill.pdf',
      );
      await controller.submitCase(initialCase.id);

      final LeaseHolderCase updatedCase = controller.visibleCases.first;
      expect(updatedCase.status, CaseStatus.submitted);
      expect(controller.documentsForCase(initialCase.id).length, greaterThanOrEqualTo(3));
    });

    test('landlord can move a submitted case to approved', () async {
      final AppController controller = AppController();
      await controller.signInDemo(UserRole.tenant);
      final LeaseHolderCase leaseCase = controller.visibleCases.first;
      await controller.uploadDocument(
        caseId: leaseCase.id,
        type: DocumentType.proofOfAddress,
        fileName: 'replacement-proof.pdf',
      );
      await controller.submitCase(leaseCase.id);

      await controller.signInDemo(UserRole.landlord);
      await controller.startReview(leaseCase.id);
      await controller.makeDecision(
        caseId: leaseCase.id,
        outcome: ReviewOutcome.approved,
        notes: 'Approved after full document review.',
      );

      final LeaseHolderCase approvedCase = controller.visibleCases.firstWhere(
        (LeaseHolderCase item) => item.id == leaseCase.id,
      );
      expect(approvedCase.status, CaseStatus.approved);
      expect(controller.decisionsForCase(leaseCase.id).first.outcome, ReviewOutcome.approved);
    });

    test('tenant cannot submit until all required documents exist', () async {
      final AppController controller = AppController();
      await controller.signInDemo(UserRole.landlord);
      final PropertyRecord property = controller.visibleProperties.first;
      await controller.createCase(
        property: property,
        tenantName: 'Jamie Tenant',
        tenantEmail: 'jamie@example.com',
        region: RegionCode.global,
      );

      await controller.signInByEmail('jamie@example.com');

      final LeaseHolderCase draftCase = controller.visibleCases.firstWhere(
        (LeaseHolderCase item) => item.status == CaseStatus.draft,
      );
      await controller.submitCase(draftCase.id);

      expect(
        controller.visibleCases.firstWhere((LeaseHolderCase item) => item.id == draftCase.id).status,
        CaseStatus.draft,
      );
    });
  });
}
