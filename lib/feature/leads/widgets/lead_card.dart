import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/leads/model/lead_model.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controller/lead_controller.dart';

class _LeadTheme {
  final Color tint;
  final Color chip;
  final String code;
  final IconData icon;
  const _LeadTheme(this.tint, this.chip, this.code, this.icon);
}

class LeadCard extends StatefulWidget {
  final LeadModel lead;

  const LeadCard({super.key, required this.lead});

  @override
  State<LeadCard> createState() => _LeadCardState();
}

class _LeadCardState extends State<LeadCard> {
  static const Color blue = Color(0xFF0756D9);
  static const Color dark = Color(0xFF172B4D);

  bool _busy = false; // blocks duplicate taps while a request is running

  LeadModel get lead => widget.lead;

  _LeadTheme get _theme {
    final name = (lead.serviceName ?? '').toLowerCase();
    if (name.contains('washing')) {
      return const _LeadTheme(Color(0xFFE4F6E6), Color(0xFF1E9E4A), 'WM',
          Icons.local_laundry_service_rounded);
    }
    if (name.contains('fridge') || name.contains('refrigerator')) {
      return const _LeadTheme(
          Color(0xFFFFEEDC), Color(0xFFF57C00), 'FR', Icons.kitchen_rounded);
    }
    if (name.contains('microwave')) {
      return const _LeadTheme(
          Color(0xFFF3E8FF), Color(0xFF8E44AD), 'MW', Icons.microwave_rounded);
    }
    if (name.contains('tv') || name.contains('led')) {
      return const _LeadTheme(
          Color(0xFFE6EEF8), Color(0xFF3F51B5), 'TV', Icons.tv_rounded);
    }
    if (name.contains(RegExp(r'\bac\b')) ||
        name.contains('air conditioner') ||
        name.contains('split')) {
      return const _LeadTheme(
          Color(0xFFE3F0FF), Color(0xFF1A73E8), 'AC', Icons.ac_unit_rounded);
    }
    return const _LeadTheme(Color(0xFFEDEFF5), Color(0xFF5B6475), 'SV',
        Icons.home_repair_service_rounded);
  }

  String _formatWhen() {
    final raw = (lead.serviceSchedule ?? '').trim().isNotEmpty
        ? lead.serviceSchedule!
        : (lead.createdAt ?? '');
    if (raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    final local = parsed.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final time = DateFormat('h:mm a').format(local);
    return sameDay
        ? 'Today, $time'
        : '${DateFormat('d MMM').format(local)}, $time';
  }

  String _amountText() {
    final raw = (lead.amount ?? '').trim();
    final value = double.tryParse(raw);
    if (value == null) return '';
    try {
      return PriceConverter.convertPrice(value).trim();
    } catch (_) {
      return value.toStringAsFixed(0);
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onAccept() {
    Get.dialog(
      ConfirmationDialog(
        icon: Images.warning,
        title: 'are_you_sure_to_accept_this_booking'.tr,
        description: 'this_booking_will_be_assigned_to_you'.tr,
        onYesPressed: () {
          Get.back();
          _guard(() async {
            await Get.find<DashboardController>().acceptBooking(lead.id!);
            await Get.find<LeadController>().getLeads(1, reload: true);
          });
        },
      ),
    );
  }

  void _onIgnore() {
    Get.dialog(
      ConfirmationDialog(
        icon: Images.warning,
        title: 'are_you_sure_to_ignore_the_booking_request'.tr,
        description: 'once_you_ignore_the_request'.tr,
        yesButtonColor: Colors.red,
        onYesPressed: () {
          Get.back();
          _guard(() async {
            await Get.find<BookingDetailsController>()
                .ignoreBookingRequest(lead.id!);
            await Get.find<LeadController>().getLeads(1, reload: true);
          });
        },
      ),
    );
  }

  void _onCancel() {
    Get.dialog(
      ConfirmationDialog(
        icon: Images.warning,
        title: 'are_you_sure_to_cancel_this_booking'.tr,
        description: 'once_you_cancel_the_request'.tr,
        yesButtonColor: Colors.red,
        onYesPressed: () async {
          Get.back();
          _guard(() async {
            final controller = Get.find<BookingDetailsController>();
            controller.setSelectedValue('canceled');
            await controller.changeBookingStatus(
              bookingId: lead.id!,
              bookingStatus: 'accepted',
              isSubBooking: false,
            );
            await Get.find<LeadController>().getLeads(1, reload: true);
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAccepted = (lead.status ?? '').toLowerCase() == 'accepted';
    final bool isOpen = lead.servicemanId == null;
    final t = _theme;

    final String serviceName = (lead.serviceName ?? '').trim().isNotEmpty
        ? lead.serviceName!
        : 'Home Appliance Repair';
    final String issue = (lead.notes ?? '').trim().isNotEmpty
        ? lead.notes!
        : 'Service required';
    final String fullAddress = (lead.customerAddress ?? '').trim().isNotEmpty
        ? lead.customerAddress!
        : ((lead.zone?.name ?? '').isNotEmpty ? lead.zone!.name! : '-');

    // The API returns the full address only to the serviceman assigned to this lead.
    // Use assignment as the visibility condition to stay aligned with the backend.
    // Unassigned leads show a 200-character preview with digits 0-9 masked.
    final bool canSeeFullAddress = !isOpen;
    final String addressPreview = fullAddress.length > 200
        ? fullAddress.substring(0, 200)
        : fullAddress;
    final String address = canSeeFullAddress
        ? fullAddress
        : addressPreview.replaceAll(RegExp(r'[0-9]'), '•');
    final String when = _formatWhen();
    final String amount = _amountText();

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 5, 10, 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF172B4D).withValues(alpha: 0.055),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep the requested horizontal Urban Company-style layout on phones.
          // Widths are compact so image, details and actions remain side by side.
          final double imageWidth = constraints.maxWidth < 360 ? 66 : 78;
          final double actionWidth = constraints.maxWidth < 360 ? 104 : 116;
          final details = _details(t, serviceName, issue, when, lead.readableId);
          final actions = _actions(isOpen, isAccepted, amount);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: imageWidth, child: _imageTile(t, imageWidth)),
                    const SizedBox(width: 7),
                    Expanded(child: details),
                    const SizedBox(width: 6),
                    Container(width: 1, color: const Color(0x22000000)),
                    const SizedBox(width: 6),
                    SizedBox(width: actionWidth, child: actions),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              _addressSection(address),
            ],
          );
        },
      ),
    );
  }

  Widget _imageTile(_LeadTheme t, double imageWidth) {
    final String? imageUrl = lead.serviceImage;
    final Widget fallback = Icon(t.icon, size: 32, color: t.chip);
    return SizedBox(
      width: imageWidth,
      child: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: t.tint,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.fromLTRB(4, 25, 4, 4),
              child: (imageUrl != null && imageUrl.isNotEmpty)
                  ? Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => fallback,
              )
                  : fallback,
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: t.chip,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(t.icon, size: 11, color: Colors.white),
                  const SizedBox(width: 3),
                  Text(
                    t.code,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(_LeadTheme t, String serviceName, String issue,
      String when, String? readableId) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          serviceName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.12,
            fontWeight: FontWeight.w800,
            color: dark,
          ),
        ),
        if ((readableId ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            'Booking ID: ${readableId!.trim()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF667085),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE680),
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.build_rounded, size: 11, color: dark),
              SizedBox(width: 4),
              Text(
                'Service / Repair',
                style: TextStyle(
                    fontSize: 9, fontWeight: FontWeight.w700, color: dark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        RichText(
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          text: TextSpan(
            style: const TextStyle(fontSize: 11, color: dark),
            children: [
              const TextSpan(
                text: 'Issue: ',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              TextSpan(
                text: issue,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        if (when.isNotEmpty) ...[
          const SizedBox(height: 3),
          _detailRow(Icons.calendar_month_rounded, when),
        ],
      ],
    );
  }

  Widget _actions(bool isOpen, bool isAccepted, String amount) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: _newBadge(),
        ),
        if (amount.isNotEmpty) ...[
          const SizedBox(height: 4),
          const Text(
            'Lead Amount',
            style: TextStyle(fontSize: 11, color: Color(0xFF374151)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: Color(0xFF8B0F3C),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        if (isOpen) ...[
          SizedBox(
            height: 34,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _onAccept,
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
              icon: _busy
                  ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
                  : const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text(
                'Accept Lead',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 30,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _onIgnore,
              style: OutlinedButton.styleFrom(
                foregroundColor: dark,
                side: const BorderSide(color: Color(0xFF1F2A5C)),
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.close_rounded, size: 14),
              label: const Text(
                'Not Interested',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ] else if (isAccepted)
          SizedBox(
            height: 38,
            child: ElevatedButton(
              onPressed: _busy ? null : _onCancel,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
              child: const Text(
                'Cancel Lead',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
          ),
      ],
    );
  }

  Widget _newBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F6E8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: Color(0xFF16A34A)),
          SizedBox(width: 4),
          Text(
            'New',
            style: TextStyle(
              color: Color(0xFF16A34A),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _addressSection(String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.location_on_rounded,
            color: Color(0xFF667085), size: 16),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            softWrap: true,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: Color(0xFF344054),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF667085), size: 14),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: const Color(0xFF344054),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
