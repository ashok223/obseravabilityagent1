import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../domain/app_models.dart';
import 'app_controller.dart';

class LeaseHolderVerificationApp extends StatelessWidget {
  const LeaseHolderVerificationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppController>(
      create: (_) => AppController(),
      child: MaterialApp(
        title: 'Lease Holder Verification',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AppView(),
      ),
    );
  }
}

class AppView extends StatelessWidget {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    if (!controller.isAuthenticated) {
      return const AuthScreen();
    }
    return const DashboardScreen();
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _createAccount = false;
  UserRole _role = UserRole.landlord;
  RegionCode _region = RegionCode.global;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.read<AppController>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFFE7F6EE), Color(0xFFF6F2E8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final bool compact = constraints.maxWidth < 900;
                    final Widget hero = Padding(
                      padding: const EdgeInsets.all(24),
                      child: _HeroPanel(compact: compact),
                    );
                    final Widget authCard = Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                                Text(
                                  _createAccount ? 'Create an account' : 'Sign in',
                                  style: Theme.of(context).textTheme.headlineMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Use demo sign-in to explore the landlord and tenant experiences, or register a new profile.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 24),
                                if (_createAccount) ...<Widget>[
                                  TextField(
                                    controller: _nameController,
                                    decoration: const InputDecoration(labelText: 'Display name'),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                TextField(
                                  controller: _emailController,
                                  decoration: const InputDecoration(labelText: 'Email address'),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<UserRole>(
                                  initialValue: _role,
                                  decoration: const InputDecoration(labelText: 'Role'),
                                  items: UserRole.values
                                      .map(
                                        (UserRole role) => DropdownMenuItem<UserRole>(
                                          value: role,
                                          child: Text(role.name),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (UserRole? value) {
                                    if (value != null) {
                                      setState(() => _role = value);
                                    }
                                  },
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<RegionCode>(
                                  initialValue: _region,
                                  decoration: const InputDecoration(labelText: 'Region'),
                                  items: RegionCode.values
                                      .map(
                                        (RegionCode region) => DropdownMenuItem<RegionCode>(
                                          value: region,
                                          child: Text(region.name),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (RegionCode? value) {
                                    if (value != null) {
                                      setState(() => _region = value);
                                    }
                                  },
                                ),
                                const SizedBox(height: 20),
                                FilledButton(
                                  onPressed: () async {
                                    if (_createAccount) {
                                      await controller.registerDemo(
                                        displayName: _nameController.text.isEmpty
                                            ? 'New ${_role.name}'
                                            : _nameController.text,
                                        email: _emailController.text.isEmpty
                                            ? 'new.${_role.name}@example.com'
                                            : _emailController.text,
                                        role: _role,
                                        region: _region,
                                      );
                                    } else {
                                      await controller.signInDemo(_role);
                                    }
                                  },
                                  child: Text(_createAccount ? 'Create account' : 'Sign in'),
                                ),
                                const SizedBox(height: 12),
                                TextButton(
                                  onPressed: () {
                                    setState(() => _createAccount = !_createAccount);
                                  },
                                  child: Text(
                                    _createAccount
                                        ? 'Use existing demo account instead'
                                        : 'Need a new account?',
                                  ),
                                ),
                                const Divider(height: 32),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: <Widget>[
                                OutlinedButton(
                                  onPressed: () => controller.signInDemo(UserRole.landlord),
                                  child: const Text('Demo landlord'),
                                ),
                                OutlinedButton(
                                  onPressed: () => controller.signInDemo(UserRole.tenant),
                                  child: const Text('Demo tenant'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                    if (compact) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          hero,
                          const SizedBox(height: 24),
                          authCard,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: hero),
                        const SizedBox(width: 24),
                        Expanded(child: authCard),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: const Color(0xFF0B6E4F),
          ),
          child: const Text(
            'Lease holder verification',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          compact
              ? 'Verify tenants across mobile and web.'
              : 'A secure workflow for landlords and tenants to complete lease holder verification.',
          style: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Text(
          'Track document collection, review decisions, audit events, and status changes in one responsive experience.',
          style: textTheme.titleMedium?.copyWith(color: const Color(0xFF44524A)),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: const <Widget>[
            _ValueChip(title: 'Cross-platform', subtitle: 'Android, iOS, web'),
            _ValueChip(title: 'Manual review', subtitle: 'Landlord-controlled decisions'),
            _ValueChip(title: 'Audit-ready', subtitle: 'Case events and review trail'),
          ],
        ),
      ],
    );
  }
}

class _ValueChip extends StatelessWidget {
  const _ValueChip({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(subtitle),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final AppUser user = controller.sessionUser!;
    final bool compact = MediaQuery.sizeOf(context).width < 840;
    final List<_NavItem> items = user.role == UserRole.landlord
        ? const <_NavItem>[
            _NavItem(label: 'Overview', icon: Icons.space_dashboard_rounded),
            _NavItem(label: 'Properties', icon: Icons.apartment_rounded),
            _NavItem(label: 'Review Queue', icon: Icons.fact_check_rounded),
            _NavItem(label: 'Audit Trail', icon: Icons.history_toggle_off_rounded),
          ]
        : const <_NavItem>[
            _NavItem(label: 'Overview', icon: Icons.home_rounded),
            _NavItem(label: 'My Cases', icon: Icons.folder_shared_rounded),
            _NavItem(label: 'Upload Docs', icon: Icons.upload_file_rounded),
            _NavItem(label: 'Status', icon: Icons.verified_user_rounded),
          ];

    final List<Widget> screens = user.role == UserRole.landlord
        ? <Widget>[
            const OverviewPanel(),
            const PropertyPanel(),
            const ReviewQueuePanel(),
            const AuditTrailPanel(),
          ]
        : <Widget>[
            const OverviewPanel(),
            const TenantCasesPanel(),
            const UploadPanel(),
            const StatusPanel(),
          ];

    final Widget navigation = compact
        ? NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (int value) => setState(() => _index = value),
            destinations: items
                .map(
                  (_NavItem item) => NavigationDestination(
                    icon: Icon(item.icon),
                    label: item.label,
                  ),
                )
                .toList(),
          )
        : NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (int value) => setState(() => _index = value),
            labelType: NavigationRailLabelType.all,
            destinations: items
                .map(
                  (_NavItem item) => NavigationRailDestination(
                    icon: Icon(item.icon),
                    label: Text(item.label),
                  ),
                )
                .toList(),
          );

    return Scaffold(
      appBar: AppBar(
        title: Text('Welcome, ${user.displayName}'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: FilledButton.tonal(
                onPressed: controller.signOut,
                child: const Text('Sign out'),
              ),
            ),
          ),
        ],
      ),
      body: Row(
        children: <Widget>[
          if (!compact) navigation,
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: screens[_index],
            ),
          ),
        ],
      ),
      bottomNavigationBar: compact ? navigation : null,
    );
  }
}

class _NavItem {
  const _NavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class OverviewPanel extends StatelessWidget {
  const OverviewPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final AppUser user = controller.sessionUser!;
    final List<LeaseHolderCase> cases = controller.visibleCases;
    final List<PropertyRecord> properties = controller.visibleProperties;

    final int openCases = cases
        .where((LeaseHolderCase item) =>
            item.status == CaseStatus.submitted ||
            item.status == CaseStatus.underReview ||
            item.status == CaseStatus.changesRequested)
        .length;

    return ListView(
      children: <Widget>[
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: <Widget>[
            _MetricCard(
              title: user.role == UserRole.landlord ? 'Properties' : 'Linked properties',
              value: '${properties.length}',
              helper: 'Portfolio attached to your account',
            ),
            _MetricCard(
              title: 'Open cases',
              value: '$openCases',
              helper: 'Cases requiring action',
            ),
            _MetricCard(
              title: 'Audit events',
              value: '${cases.isEmpty ? 0 : controller.auditForCase(cases.first.id).length}',
              helper: 'Recent secure trail entries',
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Recent verification cases', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                ...cases.take(4).map(
                  (LeaseHolderCase leaseCase) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CaseSummaryCard(leaseCase: leaseCase),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.helper,
  });

  final String title;
  final String value;
  final String helper;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Text(value, style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: 8),
              Text(helper),
            ],
          ),
        ),
      ),
    );
  }
}

class PropertyPanel extends StatefulWidget {
  const PropertyPanel({super.key});

  @override
  State<PropertyPanel> createState() => _PropertyPanelState();
}

class _PropertyPanelState extends State<PropertyPanel> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _unitController = TextEditingController();
  final TextEditingController _tenantNameController = TextEditingController();
  final TextEditingController _tenantEmailController = TextEditingController();
  RegionCode _region = RegionCode.global;
  String? _selectedPropertyId;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _unitController.dispose();
    _tenantNameController.dispose();
    _tenantEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<PropertyRecord> properties = controller.visibleProperties;
    _selectedPropertyId ??= properties.isNotEmpty ? properties.first.id : null;
    return ListView(
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: <Widget>[
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Property name'),
                  ),
                ),
                SizedBox(
                  width: 320,
                  child: TextField(
                    controller: _addressController,
                    decoration: const InputDecoration(labelText: 'Address'),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _unitController,
                    decoration: const InputDecoration(labelText: 'Unit'),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<RegionCode>(
                    initialValue: _region,
                    decoration: const InputDecoration(labelText: 'Region'),
                    items: RegionCode.values
                        .map(
                          (RegionCode region) => DropdownMenuItem<RegionCode>(
                            value: region,
                            child: Text(region.name),
                          ),
                        )
                        .toList(),
                    onChanged: (RegionCode? value) {
                      if (value != null) {
                        setState(() => _region = value);
                      }
                    },
                  ),
                ),
                FilledButton(
                  onPressed: () async {
                    await controller.createProperty(
                      name: _nameController.text,
                      address: _addressController.text,
                      unitLabel: _unitController.text,
                      region: _region,
                    );
                    _nameController.clear();
                    _addressController.clear();
                    _unitController.clear();
                  },
                  child: const Text('Add property'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Invite or register a tenant', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: <Widget>[
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedPropertyId,
                        decoration: const InputDecoration(labelText: 'Property'),
                        items: properties
                            .map(
                              (PropertyRecord property) => DropdownMenuItem<String>(
                                value: property.id,
                                child: Text(property.name),
                              ),
                            )
                            .toList(),
                        onChanged: (String? value) {
                          setState(() => _selectedPropertyId = value);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: _tenantNameController,
                        decoration: const InputDecoration(labelText: 'Tenant name'),
                      ),
                    ),
                    SizedBox(
                      width: 260,
                      child: TextField(
                        controller: _tenantEmailController,
                        decoration: const InputDecoration(labelText: 'Tenant email'),
                      ),
                    ),
                    FilledButton.tonal(
                      onPressed: _selectedPropertyId == null
                          ? null
                          : () async {
                              final PropertyRecord property = properties
                                  .firstWhere((PropertyRecord item) => item.id == _selectedPropertyId);
                              await controller.createCase(
                                property: property,
                                tenantName: _tenantNameController.text,
                                tenantEmail: _tenantEmailController.text,
                                region: _region,
                              );
                              _tenantNameController.clear();
                              _tenantEmailController.clear();
                            },
                      child: const Text('Create verification case'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        ...properties.map(
          (PropertyRecord property) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.apartment_rounded)),
                title: Text(property.name),
                subtitle: Text('${property.address} • ${property.unitLabel}'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ReviewQueuePanel extends StatelessWidget {
  const ReviewQueuePanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<LeaseHolderCase> cases = controller.visibleCases;
    return ListView(
      children: cases
          .map((LeaseHolderCase leaseCase) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _ReviewCaseCard(leaseCase: leaseCase),
              ))
          .toList(),
    );
  }
}

class _ReviewCaseCard extends StatefulWidget {
  const _ReviewCaseCard({required this.leaseCase});

  final LeaseHolderCase leaseCase;

  @override
  State<_ReviewCaseCard> createState() => _ReviewCaseCardState();
}

class _ReviewCaseCardState extends State<_ReviewCaseCard> {
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<CaseDocument> documents = controller.documentsForCase(widget.leaseCase.id);
    final List<ReviewDecisionRecord> decisions = controller.decisionsForCase(widget.leaseCase.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _CaseSummaryCard(leaseCase: widget.leaseCase),
            const SizedBox(height: 16),
            Text('Documents', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...documents.map(
              (CaseDocument document) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(document.fileName),
                subtitle: Text(document.type.name),
                trailing: Text(DateFormat.yMMMd().add_jm().format(document.uploadedAt)),
              ),
            ),
            const SizedBox(height: 12),
            if (widget.leaseCase.status == CaseStatus.submitted)
              FilledButton.tonal(
                onPressed: () => controller.startReview(widget.leaseCase.id),
                child: const Text('Move to under review'),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Decision notes',
                hintText: 'Explain approval, rejection, or requested changes.',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: <Widget>[
                FilledButton(
                  onPressed: () => controller.makeDecision(
                    caseId: widget.leaseCase.id,
                    outcome: ReviewOutcome.approved,
                    notes: _notesController.text.isEmpty
                        ? 'All documents were accepted.'
                        : _notesController.text,
                  ),
                  child: const Text('Approve'),
                ),
                FilledButton.tonal(
                  onPressed: () => controller.makeDecision(
                    caseId: widget.leaseCase.id,
                    outcome: ReviewOutcome.changesRequested,
                    notes: _notesController.text.isEmpty
                        ? 'Please upload corrected documents.'
                        : _notesController.text,
                  ),
                  child: const Text('Request changes'),
                ),
                OutlinedButton(
                  onPressed: () => controller.makeDecision(
                    caseId: widget.leaseCase.id,
                    outcome: ReviewOutcome.rejected,
                    notes: _notesController.text.isEmpty
                        ? 'The submission could not be validated.'
                        : _notesController.text,
                  ),
                  child: const Text('Reject'),
                ),
              ],
            ),
            if (decisions.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text('Latest decision', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(decisions.first.notes),
            ],
          ],
        ),
      ),
    );
  }
}

class AuditTrailPanel extends StatelessWidget {
  const AuditTrailPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<LeaseHolderCase> cases = controller.visibleCases;
    final List<AuditEventRecord> events = cases
        .expand((LeaseHolderCase leaseCase) => controller.auditForCase(leaseCase.id))
        .toList()
      ..sort((AuditEventRecord a, AuditEventRecord b) => b.occurredAt.compareTo(a.occurredAt));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Audit trail', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ...events.map(
              (AuditEventRecord event) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(event.action),
                subtitle: Text(event.details.entries.map((MapEntry<String, String> entry) {
                  return '${entry.key}: ${entry.value}';
                }).join(' • ')),
                trailing: Text(DateFormat.yMMMd().add_jm().format(event.occurredAt)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TenantCasesPanel extends StatelessWidget {
  const TenantCasesPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<LeaseHolderCase> cases = controller.visibleCases;
    return ListView(
      children: cases
          .map((LeaseHolderCase leaseCase) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _CaseSummaryCard(leaseCase: leaseCase),
                        const SizedBox(height: 12),
                        Text('Required documents: ${leaseCase.requiredDocumentTypes.map((DocumentType item) => item.name).join(', ')}'),
                        const SizedBox(height: 8),
                        Text('Landlord notes: ${leaseCase.notes}'),
                      ],
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class UploadPanel extends StatefulWidget {
  const UploadPanel({super.key});

  @override
  State<UploadPanel> createState() => _UploadPanelState();
}

class _UploadPanelState extends State<UploadPanel> {
  String? _selectedCaseId;
  DocumentType _documentType = DocumentType.leaseAgreement;
  final TextEditingController _fileNameController = TextEditingController(text: 'document.pdf');

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<LeaseHolderCase> cases = controller.visibleCases;
    _selectedCaseId ??= cases.isNotEmpty ? cases.first.id : null;
    final List<CaseDocument> documents =
        _selectedCaseId == null ? const <CaseDocument>[] : controller.documentsForCase(_selectedCaseId!);
    return ListView(
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              children: <Widget>[
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCaseId,
                    decoration: const InputDecoration(labelText: 'Verification case'),
                    items: cases
                        .map(
                          (LeaseHolderCase leaseCase) => DropdownMenuItem<String>(
                            value: leaseCase.id,
                            child: Text(leaseCase.tenantName),
                          ),
                        )
                        .toList(),
                    onChanged: (String? value) {
                      setState(() => _selectedCaseId = value);
                    },
                  ),
                ),
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<DocumentType>(
                    initialValue: _documentType,
                    decoration: const InputDecoration(labelText: 'Document type'),
                    items: DocumentType.values
                        .map(
                          (DocumentType type) => DropdownMenuItem<DocumentType>(
                            value: type,
                            child: Text(type.name),
                          ),
                        )
                        .toList(),
                    onChanged: (DocumentType? value) {
                      if (value != null) {
                        setState(() => _documentType = value);
                      }
                    },
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _fileNameController,
                    decoration: const InputDecoration(labelText: 'Filename'),
                  ),
                ),
                FilledButton(
                  onPressed: _selectedCaseId == null
                      ? null
                      : () async {
                          await controller.uploadDocument(
                            caseId: _selectedCaseId!,
                            type: _documentType,
                            fileName: _fileNameController.text,
                          );
                        },
                  child: const Text('Upload'),
                ),
                FilledButton.tonal(
                  onPressed: _selectedCaseId == null
                      ? null
                      : () async {
                          await controller.submitCase(_selectedCaseId!);
                        },
                  child: const Text('Submit case'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Uploaded documents', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                ...documents.map(
                  (CaseDocument document) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(document.fileName),
                    subtitle: Text(document.type.name),
                    trailing: Text(DateFormat.yMMMd().format(document.uploadedAt)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class StatusPanel extends StatelessWidget {
  const StatusPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.watch<AppController>();
    final List<LeaseHolderCase> cases = controller.visibleCases;
    return ListView(
      children: cases.map((LeaseHolderCase leaseCase) {
        final List<ReviewDecisionRecord> decisions = controller.decisionsForCase(leaseCase.id);
        final List<AuditEventRecord> audit = controller.auditForCase(leaseCase.id);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _CaseSummaryCard(leaseCase: leaseCase),
                  const SizedBox(height: 12),
                  if (decisions.isNotEmpty) ...<Widget>[
                    Text('Latest review: ${decisions.first.outcome.name}'),
                    const SizedBox(height: 6),
                    Text(decisions.first.notes),
                    const SizedBox(height: 12),
                  ],
                  Text('Audit entries: ${audit.length}'),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CaseSummaryCard extends StatelessWidget {
  const _CaseSummaryCard({required this.leaseCase});

  final LeaseHolderCase leaseCase;

  @override
  Widget build(BuildContext context) {
    final AppController controller = context.read<AppController>();
    final PropertyRecord property = controller.visibleProperties.firstWhere(
      (PropertyRecord item) => item.id == leaseCase.propertyId,
      orElse: () => controller.visibleProperties.isNotEmpty
          ? controller.visibleProperties.first
          : PropertyRecord(
              id: 'unknown',
              landlordId: '',
              name: 'Unknown property',
              address: '',
              unitLabel: '',
              region: RegionCode.global,
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(leaseCase.tenantName, style: Theme.of(context).textTheme.titleLarge),
            Chip(label: Text(leaseCase.status.name)),
          ],
        ),
        const SizedBox(height: 6),
        Text('${property.name} • ${property.unitLabel}'),
        Text('Updated ${DateFormat.yMMMd().add_jm().format(leaseCase.updatedAt)}'),
      ],
    );
  }
}
