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

  bool _isRefreshingAll = false;
  bool get isRefreshingAll => _isRefreshingAll;
  bool _refreshInFlight = false;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  int _offset = 1;
  int get offset => _offset;

  int _pageSize = 1;
  bool get hasMore => _offset < _pageSize;

  int _requestToken = 0;

  /// Fingerprint of the last published list – silent polls skip rebuilds when
  /// nothing changed (important when many leads are on screen).
  String _listFingerprint = '';

  // Previous first-page open leads (for stop-ring when another tech accepts).
  final Set<String> _firstPageOpenLeadIds = <String>{};

  bool _isAssigned(LeadModel lead) {
    return lead.servicemanId != null && lead.servicemanId!.trim().isNotEmpty;
  }

  String _fingerprintFor(Iterable<LeadModel> leads) {
    final buffer = StringBuffer();
    for (final lead in leads) {
      buffer
        ..write(lead.id)
        ..write('|')
        ..write(lead.status)
        ..write('|')
        ..write(lead.servicemanId)
        ..write('|')
        ..write(lead.amount)
        ..write(';');
    }
    return buffer.toString();
  }

  List<LeadModel> _parseLeads(dynamic rawData) {
    final List<LeadModel> incoming = <LeadModel>[];
    if (rawData is! List) return incoming;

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
    return incoming;
  }

  /// Loads every paginated page of leads for the logged-in serviceman.
  /// The API already scopes results to subscribed categories.
  Future<void> getLeads(
    int offset, {
    bool reload = false,
    bool silent = false,
    bool fetchAllPages = true,
  }) async {
    if (_refreshInFlight && reload && fetchAllPages && offset == 1) {
      return;
    }

    if (!reload && _leadList != null && offset != 1 && _isLoadingMore) {
      return;
    }

    if (!reload && _leadList != null && offset == 1) {
      return;
    }

    final int token = ++_requestToken;
    final bool isFirstPage = offset == 1;
    final bool loadAll = isFirstPage && fetchAllPages;
    bool listChanged = true;

    if (loadAll) {
      _refreshInFlight = true;
      if (!silent) {
        _isRefreshingAll = true;
      }
    }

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
      if (loadAll) {
        listChanged = await _loadAllPages(token: token, silent: silent);
      } else {
        listChanged =
            await _loadSinglePage(offset: offset, token: token, silent: silent);
      }
    } catch (e, stackTrace) {
      if (token != _requestToken) return;

      _errorMessage = 'Could not load leads';
      _leadList ??= <LeadModel>[];
      listChanged = true;

      if (kDebugMode) {
        debugPrint('Leads API error: $e');
        debugPrint('$stackTrace');
      }
    }

    if (token == _requestToken) {
      final bool wasBusy =
          _isLoading || _isLoadingMore || _isRefreshingAll;
      _isLoading = false;
      _isLoadingMore = false;
      _isRefreshingAll = false;
      if (loadAll) {
        _refreshInFlight = false;
      }
      if (!silent || listChanged || wasBusy) {
        update();
      }
    }
  }

  Future<bool> _loadSinglePage({
    required int offset,
    required int token,
    required bool silent,
  }) async {
    final Response response = await leadRepo.getLeads(offset: offset);
    if (token != _requestToken) return false;

    if (response.statusCode != 200) {
      _errorMessage =
          'Could not load leads (code ${response.statusCode})';
      _leadList ??= <LeadModel>[];
      if (!silent) {
        ApiChecker.checkApi(response);
      }
      return true;
    }

    final dynamic content =
        response.body is Map ? response.body['content'] : null;
    final dynamic rawData = content is Map ? content['data'] : null;
    final dynamic lastPageRaw =
        content is Map ? content['last_page'] : null;
    final List<LeadModel> incoming = _parseLeads(rawData);
    final int lastPage = int.tryParse('${lastPageRaw ?? 1}') ?? 1;

    if (offset == 1) {
      _handleFirstPageOpenLeadRinging(incoming);
      _leadMap.clear();
    }

    for (final LeadModel lead in incoming) {
      _leadMap[lead.id!] = lead;
    }

    final bool changed = _publishList(silent: silent);
    _offset = offset;
    _pageSize = lastPage;
    _errorMessage = null;
    await _alertForNewLeads(incoming);
    return changed;
  }

  Future<bool> _loadAllPages({
    required int token,
    required bool silent,
  }) async {
    final LinkedHashMap<String, LeadModel> nextMap =
        LinkedHashMap<String, LeadModel>();
    final List<LeadModel> firstPageLeads = <LeadModel>[];
    int page = 1;
    int lastPage = 1;
    String? loadError;

    while (page <= lastPage) {
      if (token != _requestToken) return false;

      final Response response = await leadRepo.getLeads(offset: page);
      if (token != _requestToken) return false;

      if (response.statusCode != 200) {
        loadError =
            'Could not load leads (code ${response.statusCode})';
        if (!silent) {
          ApiChecker.checkApi(response);
        }
        break;
      }

      final dynamic content =
          response.body is Map ? response.body['content'] : null;
      final dynamic rawData = content is Map ? content['data'] : null;
      final dynamic lastPageRaw =
          content is Map ? content['last_page'] : null;
      lastPage = int.tryParse('${lastPageRaw ?? 1}') ?? 1;

      final List<LeadModel> incoming = _parseLeads(rawData);
      if (page == 1) {
        firstPageLeads.addAll(incoming);
      }

      for (final LeadModel lead in incoming) {
        // LinkedHashMap overwrite keeps the freshest copy and drops duplicates.
        nextMap[lead.id!] = lead;
      }

      page++;
    }

    if (token != _requestToken) return false;

    if (loadError != null && nextMap.isEmpty) {
      _errorMessage = loadError;
      _leadList ??= <LeadModel>[];
      return true;
    }

    _handleFirstPageOpenLeadRinging(firstPageLeads);

    _leadMap
      ..clear()
      ..addAll(nextMap);

    _offset = lastPage;
    _pageSize = lastPage;
    _errorMessage = loadError;
    final bool changed = _publishList(silent: silent);
    await _alertForNewLeads(firstPageLeads.isNotEmpty
        ? firstPageLeads
        : nextMap.values.toList(growable: false));
    return changed || loadError != null;
  }

  void _handleFirstPageOpenLeadRinging(List<LeadModel> firstPageLeads) {
    final Map<String, LeadModel> incomingById = {
      for (final lead in firstPageLeads)
        if (lead.id != null) lead.id!: lead,
    };

    final bool anotherTechnicianAcceptedLead =
        _firstPageOpenLeadIds.any((id) {
      final LeadModel? updatedLead = incomingById[id];
      return updatedLead != null && _isAssigned(updatedLead);
    });

    if (anotherTechnicianAcceptedLead) {
      NotificationHelper.stopRinging();
    }

    final Set<String> currentOpenLeadIds = firstPageLeads
        .where((lead) => lead.id != null && !_isAssigned(lead))
        .map((lead) => lead.id!)
        .toSet();

    _firstPageOpenLeadIds
      ..clear()
      ..addAll(currentOpenLeadIds);
  }

  /// Returns true when the published list actually changed.
  bool _publishList({required bool silent}) {
    final List<LeadModel> next = _leadMap.values.toList(growable: false);
    final String fingerprint = _fingerprintFor(next);

    if (silent &&
        _leadList != null &&
        fingerprint == _listFingerprint) {
      return false;
    }

    _listFingerprint = fingerprint;
    _leadList = next;
    return true;
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || _isRefreshingAll || !hasMore) return;
    await getLeads(_offset + 1, reload: true, fetchAllPages: false);
  }

  /// Force a full refresh of every page (Home open / accept / ignore / resume).
  Future<void> refreshAll({bool silent = false}) async {
    await getLeads(1, reload: true, silent: silent, fetchAllPages: true);
  }

  Future<void> _alertForNewLeads(List<LeadModel> leads) async {
    try {
      final List<LeadModel> open = leads
          .where((lead) => lead.id != null && !_isAssigned(lead))
          .toList();

      await NotificationHelper.alertNewLeads(
        open.map((lead) => lead.id!).toList(),
        titleFor: (_) => NotificationHelper.newLeadTitle,
        bodyFor: (id) {
          final LeadModel lead =
              open.firstWhere((item) => item.id == id);
          final String category = (lead.serviceName ?? '').trim();
          // Do not include customer address/phone/notes (may contain PII).
          if (category.isNotEmpty) {
            return 'New $category lead is available in your area.';
          }
          return 'A new service lead matching your categories is available.';
        },
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('New lead alert error: $e');
      }
    }
  }
}

