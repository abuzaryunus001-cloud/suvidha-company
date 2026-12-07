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
  static const Duration _pollInterval = Duration(seconds: 5);
  static const int _pageStep = 3;
  static const double _maxContentWidth = 1200;

  Timer? _timer;
  int _visibleCount = _pageStep;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Get.find<LeadController>().getLeads(1, reload: true);
    });

    // Keep the existing live refresh behavior.
    _timer = Timer.periodic(_pollInterval, (_) {
      if (!mounted) return;
      Get.find<LeadController>().getLeads(
        1,
        reload: true,
        silent: true,
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      Get.find<LeadController>().getLeads(
        1,
        reload: true,
        silent: true,
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _showMore(LeadController controller) async {
    final int target = _visibleCount + _pageStep;

    while ((controller.leadList?.length ?? 0) < target &&
        controller.hasMore &&
        !controller.isLoadingMore) {
      await controller.loadMore();
    }

    if (mounted) {
      setState(() {
        _visibleCount = target;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LeadController>(
      builder: (leadController) {
        final leads = leadController.leadList;

        if (leads == null) {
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
            onRetry: () => leadController.getLeads(1, reload: true),
          );
        }

        final List<LeadModel> tabLeads = leads.where((item) {
          final status = (item.status ?? '').toLowerCase().replaceAll(' ', '_');
          final assigned = item.servicemanId != null && item.servicemanId!.isNotEmpty;
          switch (_selectedTab) {
            case 1:
              return assigned && ['accepted', 'confirmed', 'assigned'].contains(status);
            case 2:
              return ['ongoing', 'in_progress', 'processing'].contains(status);
            case 3:
              return status == 'completed';
            default:
              return !assigned;
          }
        }).toList();
        final int shown = tabLeads.length < _visibleCount ? tabLeads.length : _visibleCount;
        final bool canShowMore = tabLeads.length > shown ||
            (_selectedTab == 0 && leadController.hasMore);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildStatusTabs(leads),
            if (leadController.errorMessage != null)
              _message(
                leadController.errorMessage!,
                isError: true,
                onRetry: () => leadController.getLeads(1, reload: true),
              ),

            // A centered content area keeps cards aligned on wider screens.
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
                    itemCount: shown,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    separatorBuilder: (_, __) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final lead = tabLeads[index];
                      return LeadCard(
                        key: ValueKey('lead_${lead.id}'),
                        lead: lead,
                      );
                    },
                  ),
                ),
              ),
            ),

            if (canShowMore)
              Center(
                child: leadController.isLoadingMore
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: TextButton.icon(
                          onPressed: () => _showMore(leadController),
                          icon: const Icon(Icons.expand_more),
                          label: const Text('Show more leads'),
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
    int countFor(int tab) => leads.where((item) {
      final status = (item.status ?? '').toLowerCase().replaceAll(' ', '_');
      final assigned = item.servicemanId != null && item.servicemanId!.isNotEmpty;
      switch (tab) {
        case 1:
          return assigned && ['accepted', 'confirmed', 'assigned'].contains(status);
        case 2:
          return ['ongoing', 'in_progress', 'processing'].contains(status);
        case 3:
          return status == 'completed';
        default:
          return !assigned;
      }
    }).length;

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
            onTap: () => setState(() {
              _selectedTab = index;
              _visibleCount = _pageStep;
            }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF0756D9) : const Color(0xFFE8EEF9),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    const Icon(Icons.bolt_rounded, color: Colors.white, size: 17),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '${labels[index]} (${countFor(index)})',
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFF172B4D),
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
              color: isError
                  ? Colors.red
                  : const Color(0xFF5B6475),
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
