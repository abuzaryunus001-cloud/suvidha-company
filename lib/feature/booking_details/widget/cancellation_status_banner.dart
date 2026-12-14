import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:demandium_serviceman/feature/booking_details/model/cancellation_request_model.dart';
import 'package:demandium_serviceman/utils/dimensions.dart';
import 'package:demandium_serviceman/utils/styles.dart';

class CancellationStatusBanner extends StatelessWidget {
  final CancellationRequestModel request;
  final String? customerName;
  final String? serviceName;

  const CancellationStatusBanner({
    super.key,
    required this.request,
    this.customerName,
    this.serviceName,
  });

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'N/A';
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    if (request.status == CancellationRequestStatus.none) {
      return const SizedBox.shrink();
    }

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData icon;
    final String title;

    switch (request.status) {
      case CancellationRequestStatus.pending:
        bgColor = Colors.amber.shade50;
        borderColor = Colors.amber.shade700;
        textColor = Colors.amber.shade900;
        icon = Icons.hourglass_top_rounded;
        title = 'Cancellation Approval Pending';
        break;
      case CancellationRequestStatus.approved:
        bgColor = Colors.green.shade50;
        borderColor = Colors.green.shade700;
        textColor = Colors.green.shade900;
        icon = Icons.check_circle_rounded;
        title = 'Cancellation Approved – Success';
        break;
      case CancellationRequestStatus.rejected:
        bgColor = Colors.red.shade50;
        borderColor = Colors.red.shade700;
        textColor = Colors.red.shade900;
        icon = Icons.cancel_rounded;
        title = 'Cancellation Rejected';
        break;
      case CancellationRequestStatus.none:
        return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeSmall,
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: borderColor, size: 22),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(
                child: Text(
                  title,
                  style: robotoBold.copyWith(
                    color: textColor,
                    fontSize: Dimensions.fontSizeLarge,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          Text(
            'Reason: ${request.effectiveReason}',
            style: robotoRegular.copyWith(
              color: textColor,
              fontSize: Dimensions.fontSizeDefault,
            ),
          ),
          if (request.requestedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Requested: ${_formatDateTime(request.requestedAt)}',
              style: robotoRegular.copyWith(
                color: textColor.withValues(alpha: 0.85),
                fontSize: Dimensions.fontSizeSmall,
              ),
            ),
          ],
          if (request.status == CancellationRequestStatus.rejected) ...[
            const Divider(height: 16),
            Text(
              'Admin Rejection Reason: ${request.adminReason?.isNotEmpty == true ? request.adminReason : 'No reason provided'}',
              style: robotoMedium.copyWith(
                color: textColor,
                fontSize: Dimensions.fontSizeDefault,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Decision Date & Time: ${_formatDateTime(request.decidedAt)}',
              style: robotoRegular.copyWith(
                color: textColor.withValues(alpha: 0.85),
                fontSize: Dimensions.fontSizeSmall,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Original Lead Details: Booking #${request.bookingId}'
              '${customerName != null && customerName!.isNotEmpty ? ' • Customer: $customerName' : ''}'
              '${serviceName != null && serviceName!.isNotEmpty ? ' • Service: $serviceName' : ''}',
              style: robotoRegular.copyWith(
                color: textColor,
                fontSize: Dimensions.fontSizeSmall,
              ),
            ),
          ],
          if (request.status == CancellationRequestStatus.approved &&
              request.decidedAt != null) ...[
            const SizedBox(height: 4),
            Text(
              'Approved: ${_formatDateTime(request.decidedAt)}',
              style: robotoRegular.copyWith(
                color: textColor.withValues(alpha: 0.85),
                fontSize: Dimensions.fontSizeSmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
