import 'dart:async';

import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/leads/controller/lead_controller.dart';
import 'package:demandium_serviceman/feature/leads/model/lead_model.dart';
import 'lead_card.dart';

class LeadSection extends StatefulWidget {
  const LeadSection({super.key});

  @override
  State<LeadSection> createState() => _LeadSectionState();
}

class _LeadSectionState extends State<LeadSection>
    with WidgetsBindingObserver {
  /// Poll for newly assigned-category leads. Full multi-page refresh is
  /// handled by [LeadController]; unchanged fingerprints skip rebuilds.
  static const Duration _pollInterval = Duration(seconds: 8);
  static const double _maxContentWidth = 1200;

  Timer? _timer;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Get.find<LeadController>().refreshAll();
    });

    _timer = Timer.periodic(_pollInterval, (_) {
      if (!mounted) return;
      Get.find<LeadController>().refreshAll(silent: true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      Get.find<LeadController>().refreshAll(silent: true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  List<LeadModel> _filterForTab(List<LeadModel> leads, int tab) {
    return leads.where((item) {
      final status =
          (item.status ?? '').toLowerCase().replaceAll(' ', '_');
      final assigned =
          item.servicemanId != null && item.servicemanId!.isNotEmpty;
      switch (tab) {
        case 1:
          return assigned &&
              ['accepted', 'confirmed', 'assigned'].contains(status);
        case 2:
          return ['ongoing', 'in_progress', 'processing'].contains(status);
        case 3:
          return status == 'completed';
        default:
          return !assigned;
      }
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LeadController>(
      builder: (leadController) {
        final leads = leadController.leadList;

        if (leads == null ||
            (leadController.isLoading && leads.isEmpty)) {
          return const Padding(
            padding: EdgeInsets.all(Dimensions.paddingSizeDefault),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (leads.isEmpty) {
          return _message(
            leadController.errorMessage ?? 'No new leads right now',
            isError: leadController.errorMessage != null,
            onRetry: () => leadController.refreshAll(),
          );
        }

        final List<LeadModel> tabLeads = _filterForTab(leads, _selectedTab);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusTabs(leads),
            if (leadController.errorMessage != null)
              _message(
                leadController.errorMessage!,
                isError: true,
                onRetry: () => leadController.refreshAll(),
              ),
            if (tabLeads.isEmpty)
              _message(
                _selectedTab == 0
                    ? 'No new leads right now'
                    : 'No leads in this status',
                isError: false,
              )
            else
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: _maxContentWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeSmall,
                    ),
                    child: ListView.separated(
                      itemCount: tabLeads.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final lead = tabLeads[index];
                        return RepaintBoundary(
                          child: LeadCard(
                            key: ValueKey('lead_${lead.id}'),
                            lead: lead,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            if (leadController.isRefreshingAll && !leadController.isLoading)
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 4),
                child: Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],
        );
      },
    );
  }

  Widget _buildStatusTabs(List<LeadModel> leads) {
    int countFor(int tab) => _filterForTab(leads, tab).length;

    const labels = ['New Leads', 'Assigned', 'In Progress', 'Completed'];
    return SizedBox(
      height: 50,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = _selectedTab == index;
          return InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => setState(() => _selectedTab = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF0756D9)
                    : const Color(0xFFE8EEF9),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(Icons.bolt_rounded,
                        color: Colors.white, size: 17),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '${labels[index]} (${countFor(index)})',
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : const Color(0xFF172B4D),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _message(
    String text, {
    required bool isError,
    VoidCallback? onRetry,
  }) {
    final Color borderColor =
        isError ? const Color(0xFFFFA6A6) : const Color(0xFFE7EDF5);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimensions.paddingSizeDefault,
        vertical: Dimensions.paddingSizeSmall,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFFFFF3F3) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.inbox_outlined,
              color: isError ? Colors.red : const Color(0xFF5B6475),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}
