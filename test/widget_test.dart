import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gigledger/core/theme/app_theme.dart';
import 'package:gigledger/models/client_model.dart';
import 'package:gigledger/models/invoice_model.dart';
import 'package:gigledger/models/project_model.dart';
import 'package:gigledger/models/time_entry_model.dart';
import 'package:gigledger/widgets/clients/client_form_fields.dart';
import 'package:gigledger/widgets/common/app_widgets.dart';
import 'package:gigledger/widgets/dashboard/earnings_chart.dart';

void main() {
  testWidgets('DashboardStatCard and StatusBadge render in light and dark themes',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const Scaffold(
          body: Column(
            children: [
              DashboardStatCard(
                label: 'Total Earnings',
                value: 'USD 1,250.00',
                subtitle: '3 issued invoices',
                icon: Icons.trending_up,
              ),
              StatusBadge(label: 'Paid'),
              StatusBadge(label: 'Overdue'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Total Earnings'), findsOneWidget);
    expect(find.text('USD 1,250.00'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
  });

  testWidgets('Dashboard charts render without overflow', (tester) async {
    final now = DateTime.now();
    final invoice = InvoiceModel(
      id: 'inv1',
      number: 'INV-2026-0001',
      clientId: 'c1',
      clientSnapshot: const {'name': 'Acme'},
      freelancerSnapshot: const {'fullName': 'Jane'},
      currency: 'USD',
      items: const [],
      subtotalMinor: 50000,
      taxPercent: 0,
      discountMinor: 0,
      totalMinor: 50000,
      amountPaidMinor: 50000,
      issueDate: now,
      dueDate: now.add(const Duration(days: 14)),
      status: 'Paid',
    );
    const project = ProjectModel(
      id: 'p1',
      title: 'Web Redesign',
      clientId: 'c1',
      status: 'In Progress',
    );
    final entry = TimeEntryModel(
      id: 't1',
      projectId: 'p1',
      description: 'UI Design',
      startAt: now.subtract(const Duration(hours: 2)),
      endAt: now,
      durationSeconds: 7200,
      hourlyRateMinor: 5000,
      billable: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                MonthlyEarningsChart(invoices: [invoice], currency: 'USD'),
                const ProjectPerformanceChart(projects: [project]),
                BillableHoursChart(entries: [entry]),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Monthly Earnings (USD)'), findsOneWidget);
    expect(find.text('Project Performance'), findsOneWidget);
    expect(find.text('Billable vs Non-Billable'), findsOneWidget);
  });

  testWidgets('ClientFormFields adapts cleanly across mobile, tablet, and desktop',
      (tester) async {
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    final c3 = TextEditingController();
    final c4 = TextEditingController();
    final c5 = TextEditingController();
    final c6 = TextEditingController();
    final c7 = TextEditingController();
    final c8 = TextEditingController();

    for (final size in const [
      Size(360, 740), // Small mobile
      Size(412, 915), // Normal Android phone
      Size(800, 1280), // Tablet
      Size(1440, 900), // Desktop
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ClientFormFields(
                clientNameCtrl: c1,
                companyNameCtrl: c2,
                emailCtrl: c3,
                phoneCtrl: c4,
                hourlyRateCtrl: c5,
                addressCtrl: c6,
                countryCtrl: c7,
                notesCtrl: c8,
                category: ClientCategory.agency,
                currency: 'USD',
                isActive: true,
                onCategoryChanged: (_) {},
                onCurrencyChanged: (_) {},
                onActiveChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    c1.dispose();
    c2.dispose();
    c3.dispose();
    c4.dispose();
    c5.dispose();
    c6.dispose();
    c7.dispose();
    c8.dispose();
  });
}
