import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/feature/booking_details/model/cancellation_request_model.dart';
import 'package:demandium_serviceman/feature/booking_details/widget/cancellation_request_dialog.dart';
import 'package:demandium_serviceman/feature/booking_details/widget/cancellation_status_banner.dart';

void main() {
  Get.testMode = true;

  group('Technician Lead Cancellation Approval System', () {
    testWidgets(
      'Scenario 1: Technician submits request -> Admin approves -> Cancellation completed',
      (WidgetTester tester) async {
        final approvedRequest = CancellationRequestModel.fromJson({
          'id': '101',
          'booking_id': 'BK-5001',
          'reason': 'Customer requested cancellation',
          'status': 'approved',
          'admin_reason': 'Verified with customer',
          'admin_id': '1',
          'requested_at': '2026-12-14T10:00:00.000Z',
          'decided_at': '2026-12-14T10:30:00.000Z',
        });

        expect(approvedRequest.status, CancellationRequestStatus.approved);

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: CancellationStatusBanner(
                request: approvedRequest,
                customerName: 'Rahul Sharma',
                serviceName: 'AC Repair',
              ),
            ),
          ),
        );

        expect(find.text('Cancellation Approved – Success'), findsOneWidget);
        expect(
          find.text('Reason: Customer requested cancellation'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Scenario 2: Technician submits request -> Admin rejects -> Lead remains assigned with rejection details',
      (WidgetTester tester) async {
        final rejectedRequest = CancellationRequestModel.fromJson({
          'id': '102',
          'booking_id': 'BK-5002',
          'reason': 'Other',
          'custom_reason': 'Too far from current location',
          'status': 'rejected',
          'admin_reason': 'Distance is within your assigned zone.',
          'admin_id': '2',
          'requested_at': '2026-12-14T11:00:00.000Z',
          'decided_at': '2026-12-14T11:15:00.000Z',
        });

        expect(rejectedRequest.status, CancellationRequestStatus.rejected);
        expect(rejectedRequest.effectiveReason, 'Too far from current location');

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: CancellationStatusBanner(
                request: rejectedRequest,
                customerName: 'Priya Verma',
                serviceName: 'Plumbing',
              ),
            ),
          ),
        );

        expect(find.text('Cancellation Rejected'), findsOneWidget);
        expect(
          find.text(
            'Admin Rejection Reason: Distance is within your assigned zone.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('Original Lead Details: Booking #BK-5002'),
            findsOneWidget);
        expect(find.textContaining('Customer: Priya Verma'), findsOneWidget);
        expect(find.textContaining('Service: Plumbing'), findsOneWidget);
      },
    );

    testWidgets(
      'Scenario 3: Technician submits request -> Admin has not decided -> Lead remains pending approval',
      (WidgetTester tester) async {
        final pendingRequest = CancellationRequestModel.fromJson({
          'id': '103',
          'booking_id': 'BK-5003',
          'reason': 'Customer not responding',
          'status': 'pending',
          'requested_at': '2026-12-14T12:00:00.000Z',
        });

        expect(pendingRequest.status, CancellationRequestStatus.pending);

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: CancellationStatusBanner(
                request: pendingRequest,
                customerName: 'Amit Patel',
                serviceName: 'Electrical',
              ),
            ),
          ),
        );

        expect(find.text('Cancellation Approval Pending'), findsOneWidget);
        expect(find.text('Reason: Customer not responding'), findsOneWidget);
      },
    );

    testWidgets(
      'Mandatory cancellation form requires written explanation when Other is selected',
      (WidgetTester tester) async {
        String? submittedReason;
        String? submittedCustomReason;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: CancellationRequestDialog(
                onSubmit: (reason, customReason) async {
                  submittedReason = reason;
                  submittedCustomReason = customReason;
                  return true;
                },
              ),
            ),
          ),
        );

        expect(find.text('Why do you want to cancel this lead?'), findsOneWidget);

        // Select "Other"
        await tester.tap(find.text('Other'));
        await tester.pumpAndSettle();

        // Try submitting without written explanation
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(
          find.text('Please provide a written explanation.'),
          findsOneWidget,
        );
        expect(submittedReason, isNull);

        // Enter written explanation and submit
        await tester.enterText(
          find.byType(TextFormField),
          'Vehicle breakdown on the way',
        );
        await tester.ensureVisible(find.text('Submit Request'));
        await tester.tap(find.text('Submit Request'));
        await tester.pumpAndSettle();

        expect(submittedReason, 'Other');
        expect(submittedCustomReason, 'Vehicle breakdown on the way');
      },
    );
  });
}
