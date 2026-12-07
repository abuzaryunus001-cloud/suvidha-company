
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:demandium_serviceman/utils/core_export.dart';
import 'package:demandium_serviceman/feature/leads/model/lead_model.dart';
import 'package:demandium_serviceman/feature/leads/repo/lead_repo.dart';
import '../../../helper/notification_helper.dart';

class LeadController extends GetxController implements GetxService {
  final LeadRepo leadRepo;

  LeadController({required this.leadRepo});

  final LinkedHashMap<String, LeadModel> _leadMap =
  LinkedHashMap<String, LeadModel>();

  List<LeadModel>? _leadList;
  List<LeadModel>? get leadList => _leadList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoadingMore = false;
  bool get isLoadingMore => _isLoadingMore;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _offset = 1;
  int get offset => _offset;

  int _pageSize = 1;
  bool get hasMore => _offset < _pageSize;

  int _requestToken = 0;

  // Previous first-page open leads.
  final Set<String> _firstPageOpenLeadIds = <String>{};

  // A serviceman is assigned if ID is non-null and non-empty.
  bool _isAssigned(LeadModel lead) {
    return lead.servicemanId != null &&
        lead.servicemanId!.trim().isNotEmpty;
  }

  Future<void> getLeads(
      int offset, {
        bool reload = false,
        bool silent = false,
      }) async {
    if (!reload && _leadList != null && offset != 1 && _isLoadingMore) {
      return;
    }

    if (!reload && _leadList != null && offset == 1) {
      return;
    }

    final int token = ++_requestToken;
    final bool isFirstPage = offset == 1;

    if (isFirstPage) {
      if (!silent) {
        _isLoading = true;
        update();
      }
    } else {
      _isLoadingMore = true;
      update();
    }

    try {
      final Response response = await leadRepo.getLeads(offset: offset);

      if (token != _requestToken) return;

      if (response.statusCode == 200) {
        final dynamic content =
        response.body is Map ? response.body['content'] : null;

        final dynamic rawData =
        content is Map ? content['data'] : null;

        final List<LeadModel> incoming = <LeadModel>[];

        if (rawData is List) {
          for (final dynamic item in rawData) {
            try {
              if (item is Map) {
                final LeadModel lead = LeadModel.fromJson(
                  Map<String, dynamic>.from(item),
                );

                if (lead.id != null) {
                  incoming.add(lead);
                }
              }
            } catch (e) {
              if (kDebugMode) {
                debugPrint('Lead parse error: $e');
              }
            }
          }
        }

        if (isFirstPage) {
          // Map incoming leads by ID.
          final Map<String, LeadModel> incomingById = {
            for (final lead in incoming)
              if (lead.id != null) lead.id!: lead,
          };

          // Stop ringing only when a previously open lead is
          // returned by the server as assigned to another serviceman.
          final bool anotherTechnicianAcceptedLead =
          _firstPageOpenLeadIds.any((id) {
            final LeadModel? updatedLead = incomingById[id];

            return updatedLead != null && _isAssigned(updatedLead);
          });

          if (anotherTechnicianAcceptedLead) {
            NotificationHelper.stopRinging();
          }

          // Save currently open leads for the next refresh.
          final Set<String> currentOpenLeadIds = incoming
              .where(
                (lead) => lead.id != null && !_isAssigned(lead),
          )
              .map((lead) => lead.id!)
              .toSet();

          _firstPageOpenLeadIds
            ..clear()
            ..addAll(currentOpenLeadIds);

          // First page is the source of truth.
          _leadMap.clear();
        }

        for (final LeadModel lead in incoming) {
          _leadMap[lead.id!] = lead;
        }

        _leadList = _leadMap.values.toList();

        _offset = offset;

        final dynamic lastPage =
        content is Map ? content['last_page'] : null;

        _pageSize = int.tryParse('${lastPage ?? 1}') ?? 1;

        _errorMessage = null;

        await _alertForNewLeads(incoming);
      } else {
        _errorMessage =
        'Could not load leads (code ${response.statusCode})';

        _leadList ??= <LeadModel>[];

        if (!silent) {
          ApiChecker.checkApi(response);
        }
      }
    } catch (e, stackTrace) {
      if (token != _requestToken) return;

      _errorMessage = 'Could not load leads';
      _leadList ??= <LeadModel>[];

      if (kDebugMode) {
        debugPrint('Leads API error: $e');
        debugPrint('$stackTrace');
      }
    }

    if (token == _requestToken) {
      _isLoading = false;
      _isLoadingMore = false;
      update();
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !hasMore) return;

    await getLeads(_offset + 1, reload: true);
  }

  Future<void> _alertForNewLeads(List<LeadModel> leads) async {
    try {
      final List<LeadModel> open = leads
          .where(
            (lead) => lead.id != null && !_isAssigned(lead),
      )
          .toList();

      await NotificationHelper.alertNewLeads(
        open.map((lead) => lead.id!).toList(),
        titleFor: (id) {
          final LeadModel lead =
          open.firstWhere((item) => item.id == id);

          return (lead.serviceName ?? '').isNotEmpty
              ? lead.serviceName!
              : 'New Lead';
        },
        bodyFor: (id) {
          final LeadModel lead =
          open.firstWhere((item) => item.id == id);

          return (lead.notes ?? '').isNotEmpty
              ? lead.notes!
              : 'A new service request is available';
        },
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('New lead alert error: $e');
      }
    }
  }
}
