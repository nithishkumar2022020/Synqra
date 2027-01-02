import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/entra_auth_service.dart';
import '../../core/services/otel_telemetry_service.dart';
import '../../data/services/scholar_showcase_fixtures.dart';
import '../../data/services/synqra_scholar_api_client.dart';
import '../../domain/models/scholar_models.dart';

class ScholarStudioProvider extends ChangeNotifier {
  static const _kBaseUrlKey = 'scholar_base_url_v2';
  static const _kDarkModeKey = 'scholar_dark_mode_v2';
  static const _kAuthTokenKey = 'scholar_bearer_token_v2';
  static const _kUserNameKey = 'scholar_user_name_v2';
  static const _kUserEmailKey = 'scholar_user_email_v2';
  static const _kAuthModeKey =
      'scholar_auth_mode_v2'; // showcase | entra_id | firebase | dev_token | byok_visitor
  static const _kSignedInKey = 'scholar_signed_in_v2';
  static const _kByokJsonKey = 'scholar_ephemeral_byok_v2';
  static const _kShowcaseModeKey = 'scholar_showcase_mode_v2';

  final SynqraScholarApiClient _api;
  final OtelTelemetryService _otel;
  final EntraAuthService _entraAuth;

  bool _isInitialized = false;
  bool _isDarkMode = true;
  bool _isSignedIn = false;
  bool _useShowcaseFallback = true;
  bool _backendOnline = false;
  bool _autoSearchLiterature = true;
  String _baseUrl = SynqraScholarApiClient.productionBaseUrl;
  PublicBackendConfig _publicConfig = const PublicBackendConfig();
  EntraAuthSession? _entraSession;
  String _authMode = 'showcase';
  String _userName = 'Dr. Elena Rostova';
  String _userEmail = 'elena.rostova@eth.ch';
  String _bearerToken = '';
  String? _authError;
  bool _isAuthenticating = false;

  // Workspaces & Sources
  List<ScholarWorkspace> _workspaces = [
    ScholarShowcaseFixtures.showcaseWorkspace,
  ];
  String _activeWorkspaceId =
      ScholarShowcaseFixtures.showcaseWorkspace.workspaceId;
  List<ScholarSource> _sources = List.of(
    ScholarShowcaseFixtures.showcaseSources,
  );
  final Set<String> _selectedSourceIds = {};
  List<EvidenceSpanItem> _activeEvidence = List.of(
    ScholarShowcaseFixtures.showcaseEvidence,
  );
  String? _inspectedSourceId;
  bool _analyzeVisuals = true;
  bool _semanticChunking = true;
  bool _isDiscovering = false;
  bool _isUploadingPdf = false;
  List<String> _providerWarnings = [];
  final Set<DiscoveryProviderId> _enabledDiscoveryProviders = {
    DiscoveryProviderId.openalex,
    DiscoveryProviderId.crossref,
    DiscoveryProviderId.arxiv,
    DiscoveryProviderId.semanticScholar,
  };

  // Multi-Turn Grounded Chat
  List<ScholarThread> _threads = [ScholarShowcaseFixtures.showcaseThread];
  String _activeThreadId = ScholarShowcaseFixtures.showcaseThread.threadId;
  List<ScholarMessage> _messages = List.of(
    ScholarShowcaseFixtures.showcaseMessages,
  );
  bool _isStreamingReply = false;
  ScholarCitation? _selectedCitation;

  // Agentic Research Runs & Paper Drafts
  ScholarResearchRun? _activeRun = ScholarShowcaseFixtures.showcaseRun;
  List<ScholarRunEvent> _runEvents = List.of(
    ScholarShowcaseFixtures.showcaseEvents,
  );
  ScholarPaperDraft? _activeDraft = ScholarShowcaseFixtures.showcaseDraft;
  ClaimSupport? _claimFilter;
  String? _highlightedClaimId;
  int _maxSourcesBudget = 15;
  int _maxToolCallsBudget = 18;
  bool _isSubmittingRun = false;
  Timer? _runPollTimer;

  // Orchestrator & Dual-Mode BYOK
  List<OrchestratorSlot> _slots = List.of(
    ScholarShowcaseFixtures.showcaseSlots,
  );
  EphemeralByokStore _ephemeralByok = const EphemeralByokStore();
  List<VaultByokKey> _vaultKeys = [];
  String? _errorBanner;

  ScholarStudioProvider({
    required SynqraScholarApiClient api,
    required OtelTelemetryService otel,
    EntraAuthService? entraAuth,
    bool startSignedIn = false,
  }) : _api = api,
       _otel = otel,
       _entraAuth = entraAuth ?? EntraAuthService(),
       _isSignedIn = startSignedIn {
    _init();
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isUuid(String value) => _uuidPattern.hasMatch(value.trim());

  /// Never send fake `dev-user:` bearer tokens to remote production Azure
  /// (which rejects them with HTTP 500). Send only real JWTs (Entra/Firebase)
  /// or leave empty so `X-SYNQRA-BYOK` guest mode authenticates cleanly.
  String get _effectiveBearerToken {
    final trimmed = _bearerToken.trim();
    if (trimmed.isNotEmpty) {
      if (trimmed.startsWith('dev-user:') &&
          !SynqraScholarApiClient.isLocalDefaultUrl(_baseUrl)) {
        return '';
      }
      return trimmed;
    }
    if (SynqraScholarApiClient.isLocalDefaultUrl(_baseUrl)) {
      return 'dev-user:scholar-mobile';
    }
    return '';
  }

  bool get hasLiveBackendCredentials =>
      _effectiveBearerToken.isNotEmpty || _ephemeralByok.hasAnyKeys;

  // Getters
  OtelTelemetryService get otel => _otel;
  bool get isInitialized => _isInitialized;
  bool get isDarkMode => _isDarkMode;
  bool get isSignedIn => _isSignedIn;
  bool get useShowcaseFallback => _useShowcaseFallback;
  bool get backendOnline => _backendOnline;
  bool get autoSearchLiterature => _autoSearchLiterature;
  String get baseUrl => _baseUrl;
  PublicBackendConfig get publicConfig => _publicConfig;
  EntraAuthSession? get entraSession => _entraSession;
  String get entraRedirectUri => EntraAuthService.redirectUri;
  String get authMode => _authMode;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get bearerToken => _bearerToken;
  String? get authError => _authError;
  bool get isAuthenticating => _isAuthenticating;
  String? get errorBanner => _errorBanner;

  List<ScholarWorkspace> get workspaces => List.unmodifiable(_workspaces);
  ScholarWorkspace get activeWorkspace => _workspaces.firstWhere(
    (w) => w.workspaceId == _activeWorkspaceId,
    orElse: () => ScholarShowcaseFixtures.showcaseWorkspace,
  );
  List<ScholarSource> get sources => List.unmodifiable(_sources);
  Set<String> get selectedSourceIds => Set.unmodifiable(_selectedSourceIds);
  List<EvidenceSpanItem> get activeEvidence =>
      List.unmodifiable(_activeEvidence);
  String? get inspectedSourceId => _inspectedSourceId;
  bool get analyzeVisuals => _analyzeVisuals;
  bool get semanticChunking => _semanticChunking;
  bool get isDiscovering => _isDiscovering;
  bool get isUploadingPdf => _isUploadingPdf;
  List<String> get providerWarnings => List.unmodifiable(_providerWarnings);
  Set<DiscoveryProviderId> get enabledDiscoveryProviders =>
      Set.unmodifiable(_enabledDiscoveryProviders);

  List<ScholarThread> get threads => List.unmodifiable(_threads);
  ScholarThread get activeThread => _threads.firstWhere(
    (t) => t.threadId == _activeThreadId,
    orElse: () => ScholarShowcaseFixtures.showcaseThread,
  );
  List<ScholarMessage> get messages => List.unmodifiable(_messages);
  bool get isStreamingReply => _isStreamingReply;
  ScholarCitation? get selectedCitation => _selectedCitation;

  ScholarResearchRun? get activeRun => _activeRun;
  List<ScholarRunEvent> get runEvents => List.unmodifiable(_runEvents);
  ScholarPaperDraft? get activeDraft => _activeDraft;
  ClaimSupport? get claimFilter => _claimFilter;
  String? get highlightedClaimId => _highlightedClaimId;
  int get maxSourcesBudget => _maxSourcesBudget;
  int get maxToolCallsBudget => _maxToolCallsBudget;
  bool get isSubmittingRun => _isSubmittingRun;

  List<OrchestratorSlot> get slots => List.unmodifiable(_slots);
  EphemeralByokStore get ephemeralByok => _ephemeralByok;
  List<VaultByokKey> get vaultKeys => List.unmodifiable(_vaultKeys);

  int get healthySlotCount => _slots.where((s) => s.status == 'healthy').length;

  String get userInitials {
    final parts =
        _userName
            .replaceAll(RegExp(r'^Dr\.\s*', caseSensitive: false), '')
            .trim()
            .split(RegExp(r'\s+'))
            .where((p) => p.isNotEmpty)
            .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.isNotEmpty ? parts[0][0].toUpperCase() : 'SR';
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_kBaseUrlKey);
      if (savedUrl != null &&
          savedUrl.isNotEmpty &&
          !SynqraScholarApiClient.isLegacyDefaultUrl(savedUrl)) {
        _baseUrl = SynqraScholarApiClient.normalizeBaseUrl(savedUrl);
      } else {
        _baseUrl = SynqraScholarApiClient.productionBaseUrl;
      }
      _isDarkMode = prefs.getBool(_kDarkModeKey) ?? true;
      if (!_isSignedIn) {
        _isSignedIn = prefs.getBool(_kSignedInKey) ?? false;
      }
      _authMode = prefs.getString(_kAuthModeKey) ?? _authMode;
      _userName = prefs.getString(_kUserNameKey) ?? _userName;
      _userEmail = prefs.getString(_kUserEmailKey) ?? _userEmail;
      _bearerToken = prefs.getString(_kAuthTokenKey) ?? '';
      if (_authMode == 'entra_id') {
        final stored = await _entraAuth.loadSession();
        if (stored != null && stored.accessToken.isNotEmpty) {
          _entraSession = stored;
          _bearerToken = stored.accessToken;
          _userName = stored.displayName;
          _userEmail = stored.email;
        }
      }
      if (_bearerToken.startsWith('dev-user:') &&
          !SynqraScholarApiClient.isLocalDefaultUrl(_baseUrl)) {
        _bearerToken = '';
      }
      _useShowcaseFallback =
          prefs.getBool(_kShowcaseModeKey) ?? (_authMode == 'showcase');
      if (_authMode != 'showcase' && !_useShowcaseFallback) {
        _resetToCleanLiveState();
      }

      final rawByok = prefs.getString(_kByokJsonKey);
      if (rawByok != null && rawByok.isNotEmpty) {
        final decoded = jsonDecode(rawByok);
        if (decoded is Map<String, dynamic>) {
          final parsedKeys = <ByokProviderId, List<String>>{};
          for (final p in ByokProviderId.values) {
            final v = decoded[p.wire];
            if (v is List) {
              parsedKeys[p] = v.map((e) => e.toString()).toList();
            }
          }
          _ephemeralByok = EphemeralByokStore(
            keys: parsedKeys,
            strictByok: decoded['strict_byok'] == true,
          );
        }
      }
    } catch (_) {}

    _isInitialized = true;
    notifyListeners();
    if (_isSignedIn) {
      unawaited(refreshWorkspaceState());
    } else {
      unawaited(_probeAuthScreenHealth());
    }
  }

  Future<void> _probeAuthScreenHealth() async {
    final probe = await _api.resolveHealthyBackend(_baseUrl);
    _backendOnline = probe.online;
    if (probe.online) {
      if (probe.resolvedUrl != _baseUrl) {
        _baseUrl = probe.resolvedUrl;
      }
      final cfg = await _api.fetchPublicConfig(_baseUrl);
      if (cfg != null) {
        _publicConfig = cfg;
      }
      try {
        final fetchedSlots = await _api.fetchOrchestratorSlots(
          baseUrl: _baseUrl,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        if (fetchedSlots.isNotEmpty) {
          _slots = fetchedSlots;
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  void _resetToCleanLiveState() {
    final liveWs = ScholarWorkspace(
      workspaceId: 'ws-live-pending',
      title: 'Research Assistant & Search',
      description:
          'Ask any question or search OpenAlex, arXiv, Crossref & Semantic Scholar — no PDF upload required.',
      createdAt: DateTime.now(),
    );
    final liveThread = ScholarThread(
      threadId: 'thr-live-pending',
      workspaceId: liveWs.workspaceId,
      title: 'Assistant & Literature Search',
      createdAt: DateTime.now(),
    );
    _workspaces = [liveWs];
    _activeWorkspaceId = liveWs.workspaceId;
    _sources = [];
    _selectedSourceIds.clear();
    _activeEvidence = [];
    _inspectedSourceId = null;
    _threads = [liveThread];
    _activeThreadId = liveThread.threadId;
    _messages = [];
    _selectedCitation = null;
  }

  void setAutoSearchLiterature(bool enabled) {
    _autoSearchLiterature = enabled;
    notifyListeners();
  }

  void toggleAutoSearchLiterature() {
    _autoSearchLiterature = !_autoSearchLiterature;
    notifyListeners();
  }

  Future<void> _persistPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kBaseUrlKey, _baseUrl);
      await prefs.setBool(_kDarkModeKey, _isDarkMode);
      await prefs.setBool(_kSignedInKey, _isSignedIn);
      await prefs.setString(_kAuthModeKey, _authMode);
      await prefs.setString(_kUserNameKey, _userName);
      await prefs.setString(_kUserEmailKey, _userEmail);
      await prefs.setString(_kAuthTokenKey, _bearerToken);
      await prefs.setBool(_kShowcaseModeKey, _useShowcaseFallback);
      final byokJson = _ephemeralByok.toHeaderJson();
      if (byokJson != null) {
        await prefs.setString(_kByokJsonKey, byokJson);
      } else {
        await prefs.remove(_kByokJsonKey);
      }
    } catch (_) {}
  }

  void clearError() {
    _errorBanner = null;
    _authError = null;
    notifyListeners();
  }

  Future<void> toggleThemeMode() async {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> setShowcaseFallback(bool enabled) async {
    _useShowcaseFallback = enabled;
    notifyListeners();
    await _persistPrefs();
  }

  Future<void> updateEndpoint(String url, {String? customBearerToken}) async {
    _baseUrl = SynqraScholarApiClient.normalizeBaseUrl(url);
    if (customBearerToken != null) {
      _bearerToken = customBearerToken.trim();
    }
    notifyListeners();
    await _persistPrefs();
    await refreshWorkspaceState();
  }

  // Authentication ($0 Firebase Auth / Local Dev Principal / Visitor BYOK / Showcase)
  Future<bool> signInWithEmail({
    required String email,
    required String password,
    String? displayName,
    bool isSignUp = false,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      _authError = 'Enter a valid academic or personal email address.';
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      _authError = 'Password must be at least 6 characters.';
      notifyListeners();
      return false;
    }

    _isAuthenticating = true;
    _authError = null;
    notifyListeners();

    String resolvedToken =
        'dev-user:${cleanEmail.split('@').first.toLowerCase()}';
    String resolvedMode = 'dev_token';
    String resolvedName =
        (displayName != null && displayName.trim().isNotEmpty)
            ? displayName.trim()
            : _deriveNameFromEmail(cleanEmail);

    // Attempt $0 Firebase Auth first if Firebase is initialized on this platform
    try {
      final auth = FirebaseAuth.instance;
      final UserCredential cred;
      if (isSignUp) {
        cred = await auth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        if (resolvedName.isNotEmpty) {
          await cred.user?.updateDisplayName(resolvedName);
        }
      } else {
        cred = await auth.signInWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
      }
      final idToken = await cred.user?.getIdToken();
      if (idToken != null && idToken.isNotEmpty) {
        resolvedToken = idToken;
        resolvedMode = 'firebase';
      }
      if (cred.user?.displayName?.trim().isNotEmpty == true) {
        resolvedName = cred.user!.displayName!.trim();
      }
    } catch (_) {
      // Seamless fallback to RAG's local-dev principal (`Bearer dev-user:<id>`) at $0 cost
    }

    _userEmail = cleanEmail;
    _userName = resolvedName;
    _bearerToken = resolvedToken;
    _authMode = resolvedMode;
    _useShowcaseFallback = false;
    _autoSearchLiterature = true;
    _resetToCleanLiveState();
    _isSignedIn = true;
    _isAuthenticating = false;
    notifyListeners();
    await _persistPrefs();
    unawaited(refreshWorkspaceState());
    return true;
  }

  /// Mode 1: Microsoft Entra ID (Authorization Code + PKCE).
  Future<bool> signInWithEntra() async {
    _isAuthenticating = true;
    _authError = null;
    notifyListeners();
    try {
      final cfg =
          _backendOnline ? await _api.fetchPublicConfig(_baseUrl) : null;
      if (cfg != null) {
        _publicConfig = cfg;
      }
      final session = await _entraAuth.signInWithPkce(
        publicConfig: _publicConfig,
      );
      _entraSession = session;
      _bearerToken = session.accessToken;
      _userName = session.displayName;
      _userEmail = session.email;
      _authMode = 'entra_id';
      _useShowcaseFallback = false;
      _autoSearchLiterature = true;
      _resetToCleanLiveState();
      _isSignedIn = true;
      _isAuthenticating = false;
      notifyListeners();
      await _persistPrefs();
      unawaited(refreshWorkspaceState());
      return true;
    } catch (e) {
      _authError = 'Microsoft Entra ID sign-in failed: $e';
      _isAuthenticating = false;
      notifyListeners();
      return false;
    }
  }

  /// Zero-login live entry into the AI Research Assistant & 5-provider Search Engine.
  Future<void> enterLiveAssistantMode() async {
    _authError = null;
    _authMode = 'live_assistant';
    _userName = 'Researcher';
    _userEmail = 'assistant@synqra.scholar';
    _bearerToken =
        SynqraScholarApiClient.isLocalDefaultUrl(_baseUrl)
            ? 'dev-user:scholar-mobile'
            : '';
    _useShowcaseFallback = false;
    _autoSearchLiterature = true;
    _resetToCleanLiveState();
    _isSignedIn = true;
    notifyListeners();
    await _persistPrefs();
    unawaited(refreshWorkspaceState());
  }

  Future<void> enterZeroCostShowcase() async {
    _authError = null;
    _authMode = 'showcase';
    _userName = 'Showcase Researcher';
    _userEmail = 'showcase@synqra.scholar';
    _bearerToken = '';
    _useShowcaseFallback = true;
    _workspaces = [ScholarShowcaseFixtures.showcaseWorkspace];
    _activeWorkspaceId = ScholarShowcaseFixtures.showcaseWorkspace.workspaceId;
    _sources = List.of(ScholarShowcaseFixtures.showcaseSources);
    _selectedSourceIds.clear();
    _activeEvidence = List.of(ScholarShowcaseFixtures.showcaseEvidence);
    _threads = [ScholarShowcaseFixtures.showcaseThread];
    _activeThreadId = ScholarShowcaseFixtures.showcaseThread.threadId;
    _messages = List.of(ScholarShowcaseFixtures.showcaseMessages);
    _activeRun = ScholarShowcaseFixtures.showcaseRun;
    _runEvents = List.of(ScholarShowcaseFixtures.showcaseEvents);
    _activeDraft = ScholarShowcaseFixtures.showcaseDraft;
    _isSignedIn = true;
    notifyListeners();
    await _persistPrefs();
    unawaited(refreshWorkspaceState());
  }

  Future<bool> enterWithBrowserByok({
    required ByokProviderId provider,
    required String apiKey,
  }) async {
    final trimmed = apiKey.trim();
    if (trimmed.length < 8) {
      _authError = 'Paste a valid API key (at least 8 characters) to start.';
      notifyListeners();
      return false;
    }
    setEphemeralKey(provider, trimmed);
    _authError = null;
    _authMode = 'byok_visitor';
    _userName = '${provider.label} Guest';
    _userEmail = 'ephemeral-byok@local.session';
    // BYOK Guest Mode authenticates exclusively via X-SYNQRA-BYOK header on Azure.
    _bearerToken = '';
    _useShowcaseFallback = false;
    _autoSearchLiterature = true;
    _resetToCleanLiveState();
    _isSignedIn = true;
    notifyListeners();
    await _persistPrefs();
    unawaited(refreshWorkspaceState());
    return true;
  }

  Future<void> signOut() async {
    _runPollTimer?.cancel();
    if (_authMode == 'entra_id') {
      await _entraAuth.clearSession();
    }
    _entraSession = null;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    _isSignedIn = false;
    _bearerToken = '';
    _selectedCitation = null;
    notifyListeners();
    await _persistPrefs();
  }

  String _deriveNameFromEmail(String email) {
    final local = email.split('@').first;
    final words =
        local
            .replaceAll(RegExp(r'[._\-]+'), ' ')
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
            .toList();
    return words.isEmpty ? 'Researcher' : words.join(' ');
  }

  // Live Backend Sync with Automatic Port Discovery & Real Workspace Provisioning
  Future<void> refreshWorkspaceState() async {
    final probe = await _api.resolveHealthyBackend(_baseUrl);
    _backendOnline = probe.online;
    if (!probe.online) {
      notifyListeners();
      return;
    }
    if (probe.resolvedUrl != _baseUrl) {
      _baseUrl = probe.resolvedUrl;
      unawaited(_persistPrefs());
    }

    try {
      final cfg = await _api.fetchPublicConfig(_baseUrl);
      if (cfg != null) {
        _publicConfig = cfg;
      }

      if (_authMode == 'entra_id' &&
          _entraSession != null &&
          _entraSession!.isExpired) {
        try {
          final refreshed = await _entraAuth.refreshSession(
            existing: _entraSession!,
            publicConfig: _publicConfig,
          );
          if (refreshed != null) {
            _entraSession = refreshed;
            _bearerToken = refreshed.accessToken;
            unawaited(_persistPrefs());
          }
        } catch (_) {}
      }

      final fetchedSlots = await _api.fetchOrchestratorSlots(
        baseUrl: _baseUrl,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
      if (fetchedSlots.isNotEmpty) {
        _slots = fetchedSlots;
      }

      if (hasLiveBackendCredentials) {
        if (_authMode != 'showcase') {
          await _ensureLiveWorkspaceAndThread();
        } else {
          final wsList = await _api.listWorkspaces(
            baseUrl: _baseUrl,
            bearerToken: _effectiveBearerToken,
            byok: _ephemeralByok,
          );
          if (wsList.isNotEmpty) {
            _workspaces = wsList;
            if (!_workspaces.any((w) => w.workspaceId == _activeWorkspaceId)) {
              _activeWorkspaceId = _workspaces.first.workspaceId;
            }
            await _loadWorkspaceArtifacts(_activeWorkspaceId);
          }
        }

        try {
          _vaultKeys = await _api.listVaultKeys(
            baseUrl: _baseUrl,
            bearerToken: _effectiveBearerToken,
            byok: _ephemeralByok,
          );
        } catch (_) {}
      }
    } catch (e) {
      if (!_useShowcaseFallback) {
        _errorBanner = e.toString();
      }
    }
    notifyListeners();
  }

  Future<void> _ensureLiveWorkspaceAndThread({
    bool forceLiveUpgrade = false,
  }) async {
    if (!_backendOnline || !hasLiveBackendCredentials) return;
    if (forceLiveUpgrade && _authMode == 'showcase') {
      _useShowcaseFallback = false;
    }

    if (!_isUuid(_activeWorkspaceId)) {
      var wsList = await _api.listWorkspaces(
        baseUrl: _baseUrl,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
      if (wsList.isEmpty) {
        final createdWs = await _api.createWorkspace(
          baseUrl: _baseUrl,
          title: 'Research Assistant & Search',
          description:
              'Live multi-provider paper search & grounded AI synthesis — zero PDF upload required.',
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        wsList = [createdWs];
      }
      _workspaces = wsList;
      _activeWorkspaceId = wsList.first.workspaceId;
      await _loadWorkspaceArtifacts(_activeWorkspaceId);
    }

    if (!_isUuid(_activeThreadId)) {
      var thrs = await _api.listThreads(
        baseUrl: _baseUrl,
        workspaceId: _activeWorkspaceId,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
      if (thrs.isEmpty) {
        final createdThr = await _api.createThread(
          baseUrl: _baseUrl,
          workspaceId: _activeWorkspaceId,
          title: 'Assistant & Literature Search',
          sourceIds: _selectedSourceIds.where(_isUuid).toList(),
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        thrs = [createdThr];
      }
      _threads = thrs;
      _activeThreadId = thrs.first.threadId;
      _messages = await _api.listMessages(
        baseUrl: _baseUrl,
        threadId: _activeThreadId,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
    }
  }

  Future<void> _loadWorkspaceArtifacts(String workspaceId) async {
    try {
      final srcs = await _api.listSources(
        baseUrl: _baseUrl,
        workspaceId: workspaceId,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
      if (srcs.isNotEmpty || !_useShowcaseFallback) {
        _sources = srcs;
      }
      if (srcs.isNotEmpty) {
        await _hydrateEvidenceForSources(srcs.take(4).toList());
      } else if (!_useShowcaseFallback) {
        _activeEvidence = [];
      }
      final thrs = await _api.listThreads(
        baseUrl: _baseUrl,
        workspaceId: workspaceId,
        bearerToken: _effectiveBearerToken,
        byok: _ephemeralByok,
      );
      if (thrs.isNotEmpty) {
        _threads = thrs;
        _activeThreadId = thrs.first.threadId;
        _messages = await _api.listMessages(
          baseUrl: _baseUrl,
          threadId: _activeThreadId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
      } else if (!_useShowcaseFallback) {
        final createdThr = await _api.createThread(
          baseUrl: _baseUrl,
          workspaceId: workspaceId,
          title: 'Assistant & Literature Search',
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _threads = [createdThr];
        _activeThreadId = createdThr.threadId;
        _messages = [];
      }
    } catch (_) {}
  }

  Future<void> _hydrateEvidenceForSources(List<ScholarSource> targets) async {
    final collected = <String, EvidenceSpanItem>{
      for (final e in _activeEvidence)
        if (!e.sourceId.startsWith('src-showcase')) e.evidenceId: e,
    };
    for (final src in targets) {
      if (!_isUuid(src.sourceId)) continue;
      try {
        final spans = await _api.listSourceEvidence(
          baseUrl: _baseUrl,
          sourceId: src.sourceId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        for (final sp in spans) {
          collected[sp.evidenceId] = sp;
        }
      } catch (_) {}
    }
    if (collected.isNotEmpty) {
      _activeEvidence = collected.values.toList();
    }
  }

  // Workspace & Source Controls
  Future<void> selectWorkspace(String workspaceId) async {
    if (_activeWorkspaceId == workspaceId) return;
    _activeWorkspaceId = workspaceId;
    _selectedSourceIds.clear();
    notifyListeners();
    if (_backendOnline) {
      await _loadWorkspaceArtifacts(workspaceId);
      notifyListeners();
    }
  }

  Future<void> createNewWorkspace(String title, {String? description}) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        final ws = await _api.createWorkspace(
          baseUrl: _baseUrl,
          title: clean,
          description: description,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _workspaces = [ws, ..._workspaces];
        _activeWorkspaceId = ws.workspaceId;
        _sources = [];
        notifyListeners();
        return;
      } catch (e) {
        if (!_useShowcaseFallback) {
          _errorBanner = e.toString();
          notifyListeners();
          return;
        }
      }
    }
    final localWs = ScholarWorkspace(
      workspaceId: 'ws-${DateTime.now().millisecondsSinceEpoch}',
      title: clean,
      description: description,
      createdAt: DateTime.now(),
    );
    _workspaces = [localWs, ..._workspaces];
    _activeWorkspaceId = localWs.workspaceId;
    notifyListeners();
  }

  void setAnalyzeVisuals(bool value) {
    _analyzeVisuals = value;
    notifyListeners();
  }

  void setSemanticChunking(bool value) {
    _semanticChunking = value;
    notifyListeners();
  }

  void toggleDiscoveryProvider(DiscoveryProviderId provider) {
    if (_enabledDiscoveryProviders.contains(provider)) {
      if (_enabledDiscoveryProviders.length > 1) {
        _enabledDiscoveryProviders.remove(provider);
      }
    } else {
      _enabledDiscoveryProviders.add(provider);
    }
    notifyListeners();
  }

  void toggleSourceSelection(String sourceId) {
    if (_selectedSourceIds.contains(sourceId)) {
      _selectedSourceIds.remove(sourceId);
    } else {
      _selectedSourceIds.add(sourceId);
    }
    notifyListeners();
  }

  void clearSourceSelection() {
    _selectedSourceIds.clear();
    notifyListeners();
  }

  Future<void> inspectSourceEvidence(String sourceId) async {
    _inspectedSourceId = sourceId;
    notifyListeners();
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        final spans = await _api.listSourceEvidence(
          baseUrl: _baseUrl,
          sourceId: sourceId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        if (spans.isNotEmpty) {
          _activeEvidence = spans;
          notifyListeners();
          return;
        }
      } catch (_) {}
    }
    final matching =
        ScholarShowcaseFixtures.showcaseEvidence
            .where((e) => e.sourceId == sourceId)
            .toList();
    if (matching.isNotEmpty) {
      _activeEvidence = matching;
      notifyListeners();
    }
  }

  Future<void> runDiscovery(String query) async {
    final clean = query.trim();
    if (clean.length < 2) return;
    _isDiscovering = true;
    _providerWarnings = [];
    _errorBanner = null;
    notifyListeners();

    try {
      if (_backendOnline && hasLiveBackendCredentials) {
        await _ensureLiveWorkspaceAndThread(forceLiveUpgrade: true);
        final result = await _api.discoverSources(
          baseUrl: _baseUrl,
          workspaceId: _activeWorkspaceId,
          query: clean,
          providers: _enabledDiscoveryProviders.toList(),
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _providerWarnings = result.providerErrors;
        final cleanedExisting =
            _sources
                .where((s) => !s.sourceId.startsWith('src-showcase'))
                .toList();
        final existingIds = cleanedExisting.map((s) => s.sourceId).toSet();
        final fresh =
            result.sources
                .where((s) => !existingIds.contains(s.sourceId))
                .toList();
        _sources = [...fresh, ...cleanedExisting];
        await _hydrateEvidenceForSources(fresh.take(4).toList());
        _isDiscovering = false;
        notifyListeners();
        return;
      }

      if (_authMode != 'showcase') {
        final direct = await _api.discoverPublicLiteratureDirect(
          workspaceId: _activeWorkspaceId,
          query: clean,
          providers: _enabledDiscoveryProviders.toList(),
        );
        _providerWarnings = direct.warnings;
        if (direct.sources.isNotEmpty) {
          final existingIds = _sources.map((s) => s.sourceId).toSet();
          final fresh =
              direct.sources
                  .where((s) => !existingIds.contains(s.sourceId))
                  .toList();
          _sources = [
            ...fresh,
            ..._sources.where((s) => !s.sourceId.startsWith('src-showcase')),
          ];
          _activeEvidence = [...direct.evidence, ..._activeEvidence];
          _isDiscovering = false;
          notifyListeners();
          return;
        }
      }
    } catch (e) {
      if (!_useShowcaseFallback) {
        _errorBanner = e.toString();
        _isDiscovering = false;
        notifyListeners();
        return;
      }
    }

    // Showcase / offline scholarly discovery simulation with OTel span recording
    final trace = _otel.startTrace();
    await Future.delayed(const Duration(milliseconds: 260));
    final synth = ScholarSource(
      sourceId: 'src-disc-${DateTime.now().millisecondsSinceEpoch}',
      workspaceId: _activeWorkspaceId,
      kind: 'scholarly_record',
      title: 'Empirical Synthesis on "$clean" Across Fault-Tolerant Lattices',
      doi: '10.48550/arXiv.2501.08412',
      provider: _enabledDiscoveryProviders.first.wire,
      publisher: _enabledDiscoveryProviders.first.label,
      publishedAt: '2026-02-14',
      authors: const [
        ScholarAuthor(name: 'A. Fowler'),
        ScholarAuthor(name: 'C. Gidney'),
      ],
      accessLevel: 'full_text',
      license: 'CC-BY-4.0',
      chunkCount: 28,
    );
    _sources = [synth, ..._sources];
    _otel.recordSpan(
      traceId: trace.traceId,
      spanId: trace.spanId,
      traceparent: trace.traceparent,
      operation: 'sources.discover.showcase',
      method: 'POST',
      path: '/api/v1/research/workspaces/$_activeWorkspaceId/discover',
      statusCode: 200,
      durationMs: 260,
    );
    _isDiscovering = false;
    notifyListeners();
  }

  Future<ScholarSource?> ingestPdfSource({
    required String filename,
    List<int>? bytes,
    String? filePath,
  }) async {
    _isUploadingPdf = true;
    _errorBanner = null;
    notifyListeners();

    try {
      if (_backendOnline &&
          hasLiveBackendCredentials &&
          (bytes != null || filePath != null)) {
        final uploaded = await _api.uploadWorkspacePdf(
          baseUrl: _baseUrl,
          workspaceId: _activeWorkspaceId,
          filename: filename,
          bytes: bytes,
          filePath: filePath,
          analyzeVisuals: _analyzeVisuals,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _sources = [
          uploaded,
          ..._sources.where((s) => s.sourceId != uploaded.sourceId),
        ];
        _isUploadingPdf = false;
        notifyListeners();
        return uploaded;
      }
    } catch (e) {
      if (!_useShowcaseFallback) {
        _errorBanner = e.toString();
        _isUploadingPdf = false;
        notifyListeners();
        return null;
      }
    }

    final trace = _otel.startTrace();
    await Future.delayed(const Duration(milliseconds: 220));
    final estimatedChunks =
        (((bytes?.length ?? 920000) / 3400).clamp(12, 180)).round();
    final simulated = ScholarSource(
      sourceId: 'src-pdf-${DateTime.now().millisecondsSinceEpoch}',
      workspaceId: _activeWorkspaceId,
      kind: 'uploaded_pdf',
      title: filename,
      provider: _analyzeVisuals ? 'pypdf + pypdfium2 visual' : 'pypdf text',
      accessLevel: 'user_provided',
      ingestionStatus: 'indexed',
      chunkCount: estimatedChunks,
    );
    _sources = [simulated, ..._sources];
    _otel.recordSpan(
      traceId: trace.traceId,
      spanId: trace.spanId,
      traceparent: trace.traceparent,
      operation: 'sources.upload_pdf.showcase',
      method: 'POST',
      path: '/api/v1/research/workspaces/$_activeWorkspaceId/sources/pdf',
      statusCode: 201,
      durationMs: 220,
    );
    _isUploadingPdf = false;
    notifyListeners();
    return simulated;
  }

  Future<void> removeSource(String sourceId) async {
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        await _api.deleteSource(
          baseUrl: _baseUrl,
          sourceId: sourceId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
      } catch (_) {}
    }
    _sources = _sources.where((s) => s.sourceId != sourceId).toList();
    _selectedSourceIds.remove(sourceId);
    notifyListeners();
  }

  // Multi-Turn Grounded Chat & Citation Selection
  void selectCitation(ScholarCitation? citation) {
    _selectedCitation = citation;
    notifyListeners();
  }

  Future<void> createChatThread({String? title}) async {
    final threadTitle =
        (title != null && title.trim().isNotEmpty)
            ? title.trim()
            : 'Inquiry ${_threads.length + 1}';
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        final created = await _api.createThread(
          baseUrl: _baseUrl,
          workspaceId: _activeWorkspaceId,
          title: threadTitle,
          sourceIds: _selectedSourceIds.where(_isUuid).toList(),
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _threads = [created, ..._threads];
        _activeThreadId = created.threadId;
        _messages = [];
        notifyListeners();
        return;
      } catch (_) {}
    }
    final local = ScholarThread(
      threadId: 'thr-${DateTime.now().millisecondsSinceEpoch}',
      workspaceId: _activeWorkspaceId,
      title: threadTitle,
      createdAt: DateTime.now(),
    );
    _threads = [local, ..._threads];
    _activeThreadId = local.threadId;
    _messages = [];
    notifyListeners();
  }

  Future<void> selectThread(String threadId) async {
    _activeThreadId = threadId;
    _selectedCitation = null;
    notifyListeners();
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        _messages = await _api.listMessages(
          baseUrl: _baseUrl,
          threadId: threadId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        notifyListeners();
      } catch (_) {}
    }
  }

  Future<void> sendGroundedPrompt(String prompt) async {
    final clean = prompt.trim();
    if (clean.isEmpty || _isStreamingReply) return;

    _errorBanner = null;
    final userMsg = ScholarMessage(
      messageId: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      threadId: _activeThreadId,
      role: 'user',
      content: clean,
      createdAt: DateTime.now(),
    );
    final assistantId = 'ast-${DateTime.now().millisecondsSinceEpoch}';
    var assistantMsg = ScholarMessage(
      messageId: assistantId,
      threadId: _activeThreadId,
      role: 'assistant',
      content: '',
      providerUsed: _ephemeralByok.hasAnyKeys ? 'byok' : 'gemini',
      modelUsed: 'gemini-2.5-flash',
      isByok: _ephemeralByok.hasAnyKeys,
      createdAt: DateTime.now(),
    );

    _messages = [..._messages, userMsg, assistantMsg];
    _isStreamingReply = true;
    notifyListeners();

    final sw = Stopwatch()..start();
    try {
      if (_backendOnline && hasLiveBackendCredentials) {
        await _ensureLiveWorkspaceAndThread(forceLiveUpgrade: true);

        final hasOnlyShowcaseSources =
            _sources.isEmpty ||
            _sources.every((s) => s.sourceId.startsWith('src-showcase'));
        final shouldAutoSearch =
            _selectedSourceIds.isEmpty &&
            (_autoSearchLiterature || hasOnlyShowcaseSources) &&
            clean.length >= 3;

        if (shouldAutoSearch) {
          assistantMsg = assistantMsg.copyWith(
            content:
                'Searching OpenAlex, arXiv, Crossref & Semantic Scholar for “$clean”…',
          );
          _replaceLastAssistant(assistantMsg);

          try {
            final disc = await _api.discoverSources(
              baseUrl: _baseUrl,
              workspaceId: _activeWorkspaceId,
              query: clean,
              providers: _enabledDiscoveryProviders.toList(),
              bearerToken: _effectiveBearerToken,
              byok: _ephemeralByok,
            );
            if (disc.sources.isNotEmpty) {
              final cleanedExisting =
                  _sources
                      .where((s) => !s.sourceId.startsWith('src-showcase'))
                      .toList();
              final existingIds =
                  cleanedExisting.map((s) => s.sourceId).toSet();
              final fresh =
                  disc.sources
                      .where((s) => !existingIds.contains(s.sourceId))
                      .toList();
              _sources = [...fresh, ...cleanedExisting];
              await _hydrateEvidenceForSources(fresh.take(5).toList());
              notifyListeners();
            }
          } catch (_) {
            // Non-fatal: backend chat route also supports assistant fallback.
          }
        }

        var buffer = '';
        var cits = const <ScholarCitation>[];
        String? provider = assistantMsg.providerUsed;
        String? model = assistantMsg.modelUsed;
        var autoDiscoveredOnServer = 0;

        await for (final evt in _api.streamThreadReply(
          baseUrl: _baseUrl,
          threadId: _activeThreadId,
          content: clean,
          sourceIds: _selectedSourceIds.where(_isUuid).toList(),
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        )) {
          final name = evt['event']?.toString() ?? '';
          final data = evt['data'];
          if (data is! Map<String, dynamic>) continue;

          if (name == 'meta') {
            provider = data['provider']?.toString() ?? provider;
            model = data['model']?.toString() ?? model;
            if (data['auto_discovered_sources'] is int) {
              autoDiscoveredOnServer = data['auto_discovered_sources'] as int;
            }
          } else if (name == 'answer_chunk' ||
              data.containsKey('text') ||
              data.containsKey('chunk')) {
            final delta =
                (data['text'] ?? data['chunk'] ?? data['answer_chunk'] ?? '')
                    .toString();
            buffer += delta;
          } else if (name == 'citations' && data['citations'] is List) {
            final raw = data['citations'] as List;
            cits = [
              for (var i = 0; i < raw.length; i++)
                if (raw[i] is Map<String, dynamic>)
                  _enrichCitationWithEvidence(
                    ScholarCitation.fromJson(
                      raw[i] as Map<String, dynamic>,
                      i + 1,
                    ),
                  ),
            ];
            if (cits.isNotEmpty) _selectedCitation = cits.first;
          } else if (name == 'error') {
            throw ScholarApiException(
              500,
              (data['detail'] ?? 'Stream error').toString(),
            );
          }

          assistantMsg = assistantMsg.copyWith(
            content: buffer,
            citations: cits,
            providerUsed: provider,
            modelUsed: model,
            latencyMs: sw.elapsedMilliseconds,
          );
          _replaceLastAssistant(assistantMsg);
        }

        if (autoDiscoveredOnServer > 0) {
          try {
            final latestSrcs = await _api.listSources(
              baseUrl: _baseUrl,
              workspaceId: _activeWorkspaceId,
              bearerToken: _effectiveBearerToken,
              byok: _ephemeralByok,
            );
            if (latestSrcs.isNotEmpty) {
              _sources = latestSrcs;
              await _hydrateEvidenceForSources(latestSrcs.take(5).toList());
            }
          } catch (_) {}
        }

        _isStreamingReply = false;
        notifyListeners();
        return;
      }

      if (_authMode != 'showcase') {
        assistantMsg = assistantMsg.copyWith(
          content: 'Searching OpenAlex & Crossref public scholarly indexes…',
          providerUsed: 'openalex+crossref',
          modelUsed: 'live-search',
        );
        _replaceLastAssistant(assistantMsg);

        final direct = await _api.discoverPublicLiteratureDirect(
          workspaceId: _activeWorkspaceId,
          query: clean,
          providers: _enabledDiscoveryProviders.toList(),
        );
        if (direct.sources.isNotEmpty) {
          final existingIds = _sources.map((s) => s.sourceId).toSet();
          final fresh =
              direct.sources
                  .where((s) => !existingIds.contains(s.sourceId))
                  .toList();
          _sources = [
            ...fresh,
            ..._sources.where((s) => !s.sourceId.startsWith('src-showcase')),
          ];
          _activeEvidence = [...direct.evidence, ..._activeEvidence];

          final topSources = direct.sources.take(4).toList();
          final builtCitations = <ScholarCitation>[];
          final synthesis = StringBuffer(
            'Live scholarly search found **${direct.sources.length} papers** for “$clean” (sign in with Microsoft Entra ID or add a BYOK key for full Azure LLM prose synthesis):\n\n',
          );
          for (var i = 0; i < topSources.length; i++) {
            final s = topSources[i];
            final ev =
                direct.evidence
                    .where((e) => e.sourceId == s.sourceId)
                    .firstOrNull;
            final snippet =
                ev != null && ev.text.isNotEmpty
                    ? (ev.text.length > 260
                        ? '${ev.text.substring(0, 260)}…'
                        : ev.text)
                    : 'Indexed bibliographic record (${s.authorsLabel}${s.doi != null ? ', DOI ${s.doi}' : ''}).';
            synthesis.writeln(
              '• **${s.title}** (${s.authorsLabel}${s.publishedAt != null ? ', ${s.publishedAt!.split('-').first}' : ''}) — $snippet [${i + 1}]\n',
            );
            builtCitations.add(
              ScholarCitation(
                index: i + 1,
                sourceId: s.sourceId,
                filename: s.title,
                page: 1,
                section: 'Abstract',
                excerpt: ev?.text ?? snippet,
              ),
            );
          }
          assistantMsg = assistantMsg.copyWith(
            content: synthesis.toString().trim(),
            citations: builtCitations,
            latencyMs: sw.elapsedMilliseconds,
          );
          if (builtCitations.isNotEmpty) {
            _selectedCitation = builtCitations.first;
          }
          _replaceLastAssistant(assistantMsg);
          _isStreamingReply = false;
          notifyListeners();
          return;
        }
      }
    } catch (e) {
      if (!_useShowcaseFallback) {
        _errorBanner = e.toString();
        _messages = _messages.where((m) => m.messageId != assistantId).toList();
        _isStreamingReply = false;
        notifyListeners();
        return;
      }
    }

    // Showcase grounded token stream fallback
    final trace = _otel.startTrace();
    const chunks = [
      'Across the scoped corpus, hybrid pgvector HNSW (768-D) and PostgreSQL lexical RRF ',
      'fusion confirm exponential sub-threshold error suppression of Lambda = 2.14 +/- 0.02 ',
      'when scaling planar surface codes from d=5 to d=7 [1].\n\n',
      'While neural ensemble syndrome decoders reduce logical error rates by 18% ',
      'relative to MWPM within the 1.1 us cycle budget up to d=7 [2], ',
      'long-duration memory fidelity remains bounded by correlated substrate ',
      'quasiparticle bursts requiring multi-level leakage removal [3].',
    ];
    final cits = ScholarShowcaseFixtures.showcaseMessages.last.citations;
    var acc = '';
    for (final piece in chunks) {
      await Future.delayed(const Duration(milliseconds: 28));
      acc += piece;
      assistantMsg = assistantMsg.copyWith(
        content: acc,
        citations: cits,
        latencyMs: sw.elapsedMilliseconds,
      );
      _replaceLastAssistant(assistantMsg);
    }
    _selectedCitation ??= cits.first;
    sw.stop();
    _otel.recordSpan(
      traceId: trace.traceId,
      spanId: trace.spanId,
      traceparent: trace.traceparent,
      operation: 'chat.stream.showcase',
      method: 'POST',
      path: '/api/v1/research/threads/$_activeThreadId/messages/stream',
      statusCode: 200,
      durationMs: sw.elapsedMilliseconds,
      providerUsed: assistantMsg.providerUsed,
      modelUsed: assistantMsg.modelUsed,
      isByok: _ephemeralByok.hasAnyKeys,
    );
    _isStreamingReply = false;
    notifyListeners();
  }

  ScholarCitation _enrichCitationWithEvidence(ScholarCitation raw) {
    if (raw.excerpt.isNotEmpty &&
        !raw.excerpt.startsWith('Grounded evidence span from ') &&
        raw.excerpt != 'Verified passage extracted from indexed page.') {
      return raw;
    }
    for (final ev in _activeEvidence) {
      if (raw.sourceId != null && ev.sourceId == raw.sourceId) {
        return ScholarCitation(
          index: raw.index,
          sourceId: raw.sourceId,
          filename: raw.filename,
          page: raw.page ?? ev.page,
          section: raw.section ?? ev.section,
          excerpt: ev.text,
        );
      }
    }
    for (final src in _sources) {
      if (src.sourceId == raw.sourceId || src.title == raw.filename) {
        for (final ev in _activeEvidence) {
          if (ev.sourceId == src.sourceId) {
            return ScholarCitation(
              index: raw.index,
              sourceId: src.sourceId,
              filename: src.title,
              page: raw.page ?? ev.page,
              section: raw.section ?? ev.section,
              excerpt: ev.text,
            );
          }
        }
      }
    }
    return raw;
  }

  void _replaceLastAssistant(ScholarMessage updated) {
    final idx = _messages.indexWhere((m) => m.messageId == updated.messageId);
    if (idx != -1) {
      final copy = List<ScholarMessage>.of(_messages);
      copy[idx] = updated;
      _messages = copy;
      notifyListeners();
    }
  }

  // Bounded Agentic Research Runs & Paper Draft Studio
  void setBudgets({int? maxSources, int? maxToolCalls}) {
    if (maxSources != null) _maxSourcesBudget = maxSources.clamp(3, 50);
    if (maxToolCalls != null) _maxToolCallsBudget = maxToolCalls.clamp(4, 50);
    notifyListeners();
  }

  void setClaimFilter(ClaimSupport? filter) {
    _claimFilter = filter;
    notifyListeners();
  }

  void highlightClaim(String? claimId) {
    _highlightedClaimId = claimId;
    notifyListeners();
  }

  List<EvidenceSpanItem> evidenceForClaim(ScholarClaim claim) {
    if (claim.evidenceIds.isEmpty) return const [];
    final idSet = claim.evidenceIds.toSet();
    final combined = <String, EvidenceSpanItem>{
      for (final s in ScholarShowcaseFixtures.showcaseEvidence) s.evidenceId: s,
      for (final s in _activeEvidence) s.evidenceId: s,
    };
    return combined.values.where((e) => idSet.contains(e.evidenceId)).toList();
  }

  Future<void> startBoundedResearchRun(String question) async {
    final clean = question.trim();
    if (clean.length < 5 || _isSubmittingRun) return;

    _isSubmittingRun = true;
    _errorBanner = null;
    notifyListeners();

    try {
      if (_backendOnline && hasLiveBackendCredentials) {
        await _ensureLiveWorkspaceAndThread(forceLiveUpgrade: true);
        final run = await _api.submitRun(
          baseUrl: _baseUrl,
          workspaceId: _activeWorkspaceId,
          question: clean,
          maxSources: _maxSourcesBudget,
          maxToolCalls: _maxToolCallsBudget,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _activeRun = run;
        _runEvents = [];
        _isSubmittingRun = false;
        notifyListeners();
        _startRunPolling(run.runId);
        return;
      }
    } catch (e) {
      if (!_useShowcaseFallback) {
        _errorBanner = e.toString();
        _isSubmittingRun = false;
        notifyListeners();
        return;
      }
    }

    // Showcase bounded run progression
    final trace = _otel.startTrace();
    final runId = 'run-${DateTime.now().millisecondsSinceEpoch}';
    _activeRun = ScholarResearchRun(
      runId: runId,
      workspaceId: _activeWorkspaceId,
      question: clean,
      maxSources: _maxSourcesBudget,
      maxToolCalls: _maxToolCallsBudget,
      maxRuntimeSeconds: 600,
      status: 'searching',
      subQuestions: [
        'Primary empirical benchmarks for "$clean"',
        'Methodological limitations & conflicting measurements',
      ],
      reflectionRounds: 1,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _runEvents = [
      ScholarRunEvent(
        eventId: 1,
        eventType: 'planning_completed',
        payload: {'message': 'Planned bounded run ($clean)'},
        createdAt: DateTime.now(),
      ),
    ];
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 240));
    _runEvents = [
      ..._runEvents,
      ScholarRunEvent(
        eventId: 2,
        eventType: 'synthesis_completed',
        payload: const {
          'message':
              'Validated claim citations against workspace evidence spans; draft ready for review',
        },
        createdAt: DateTime.now(),
      ),
    ];
    _activeRun = ScholarResearchRun(
      runId: runId,
      workspaceId: _activeWorkspaceId,
      question: clean,
      maxSources: _maxSourcesBudget,
      maxToolCalls: _maxToolCallsBudget,
      maxRuntimeSeconds: 600,
      status: 'completed',
      subQuestions: _activeRun!.subQuestions,
      reflectionRounds: 2,
      createdAt: _activeRun!.createdAt,
      updatedAt: DateTime.now(),
    );
    _activeDraft = ScholarShowcaseFixtures.showcaseDraft.copyWith(
      title: 'Literature Review: $clean',
      reviewStatus: 'needs_review',
    );
    _otel.recordSpan(
      traceId: trace.traceId,
      spanId: trace.spanId,
      traceparent: trace.traceparent,
      operation: 'runs.submit.showcase',
      method: 'POST',
      path: '/api/v1/research/workspaces/$_activeWorkspaceId/runs',
      statusCode: 202,
      durationMs: 240,
    );
    _isSubmittingRun = false;
    notifyListeners();
  }

  void _startRunPolling(String runId) {
    _runPollTimer?.cancel();
    _runPollTimer = Timer.periodic(const Duration(seconds: 2), (timer) async {
      try {
        final run = await _api.getRun(
          baseUrl: _baseUrl,
          runId: runId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        _activeRun = run;
        final lastId = _runEvents.isEmpty ? 0 : _runEvents.last.eventId;
        final nextEvents = await _api.listRunEvents(
          baseUrl: _baseUrl,
          runId: runId,
          afterEventId: lastId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        if (nextEvents.isNotEmpty) {
          _runEvents = [..._runEvents, ...nextEvents];
        }
        if (!run.isActive) {
          timer.cancel();
          final draft = await _api.getRunDraft(
            baseUrl: _baseUrl,
            runId: runId,
            bearerToken: _effectiveBearerToken,
            byok: _ephemeralByok,
          );
          if (draft != null) _activeDraft = draft;
        }
        notifyListeners();
      } catch (_) {
        timer.cancel();
      }
    });
  }

  Future<void> cancelActiveRun() async {
    final run = _activeRun;
    if (run == null || !run.isActive) return;
    _runPollTimer?.cancel();
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        _activeRun = await _api.cancelRun(
          baseUrl: _baseUrl,
          runId: run.runId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        notifyListeners();
        return;
      } catch (_) {}
    }
    _activeRun = ScholarResearchRun(
      runId: run.runId,
      workspaceId: run.workspaceId,
      question: run.question,
      maxSources: run.maxSources,
      maxToolCalls: run.maxToolCalls,
      maxRuntimeSeconds: run.maxRuntimeSeconds,
      status: 'cancelled',
      subQuestions: run.subQuestions,
      reflectionRounds: run.reflectionRounds,
      createdAt: run.createdAt,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
  }

  Future<void> saveDraftEdits({
    required String title,
    required List<ScholarPaperSection> sections,
  }) async {
    final cur = _activeDraft;
    if (cur == null) return;
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        _activeDraft = await _api.updateDraft(
          baseUrl: _baseUrl,
          draftId: cur.draftId,
          title: title,
          sections: sections,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        notifyListeners();
        return;
      } catch (e) {
        if (!_useShowcaseFallback) {
          _errorBanner = e.toString();
          notifyListeners();
          return;
        }
      }
    }
    _activeDraft = cur.copyWith(
      title: title.trim(),
      version: cur.version + 1,
      sections: sections,
    );
    notifyListeners();
  }

  Future<void> reviewActiveDraft(String decision) async {
    final cur = _activeDraft;
    if (cur == null) return;
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        _activeDraft = await _api.reviewDraft(
          baseUrl: _baseUrl,
          draftId: cur.draftId,
          reviewStatus: decision,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
        notifyListeners();
        return;
      } catch (e) {
        if (!_useShowcaseFallback) {
          _errorBanner = e.toString();
          notifyListeners();
          return;
        }
      }
    }
    _activeDraft = cur.copyWith(reviewStatus: decision);
    notifyListeners();
  }

  Future<String> generateExportPayload(ExportFormatId format) async {
    final cur = _activeDraft;
    if (cur == null) throw StateError('No active draft to export');
    if (!cur.isApproved) {
      throw StateError('Approve the draft before exporting');
    }
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        return await _api.exportDraftContent(
          baseUrl: _baseUrl,
          draftId: cur.draftId,
          format: format,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
      } catch (_) {}
    }

    switch (format) {
      case ExportFormatId.markdown:
        final buf = StringBuffer('# ${cur.title}\n\n');
        for (final s in cur.sections) {
          buf.writeln('## ${s.heading}\n\n${s.content}\n');
        }
        return buf.toString();
      case ExportFormatId.latex:
        final buf = StringBuffer(
          '\\documentclass{article}\n\\title{${cur.title}}\n\\begin{document}\n\\maketitle\n',
        );
        for (final s in cur.sections) {
          buf.writeln('\\section{${s.heading}}\n${s.content}\n');
        }
        buf.writeln('\\end{document}');
        return buf.toString();
      case ExportFormatId.bibtex:
        return _sources
            .map(
              (s) =>
                  '@article{${s.sourceId.replaceAll('-', '_')},\n'
                  '  title = {${s.title}},\n'
                  '  author = {${s.authorsLabel}},\n'
                  '  doi = {${s.doi ?? 'N/A'}},\n'
                  '  year = {${s.publishedAt?.split('-').first ?? '2025'}}\n}',
            )
            .join('\n\n');
      case ExportFormatId.docx:
        return '[DOCX Package Ready] ${cur.title} (${cur.sections.length} sections, ${cur.claims.length} audited claims)';
    }
  }

  // Dual-Mode BYOK Management
  void setEphemeralKey(ByokProviderId provider, String rawKey) {
    final next = Map<ByokProviderId, List<String>>.of(_ephemeralByok.keys);
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      next.remove(provider);
    } else {
      next[provider] = [trimmed];
    }
    _ephemeralByok = _ephemeralByok.copyWith(keys: next);
    notifyListeners();
    unawaited(_persistPrefs());
  }

  void setStrictByok(bool strict) {
    _ephemeralByok = _ephemeralByok.copyWith(strictByok: strict);
    notifyListeners();
    unawaited(_persistPrefs());
  }

  Future<({bool valid, int latencyMs, String model, String? error})>
  verifyAndSaveKey({
    required ByokProviderId provider,
    required String apiKey,
    required bool saveToServerVault,
    String? label,
  }) async {
    final trimmed = apiKey.trim();
    if (trimmed.length < 8) {
      return (
        valid: false,
        latencyMs: 0,
        model: provider.defaultModel,
        error: 'Key must be at least 8 characters.',
      );
    }

    if (_backendOnline && (!saveToServerVault || hasLiveBackendCredentials)) {
      try {
        final verification = await _api.verifyKey(
          baseUrl: _baseUrl,
          provider: provider,
          apiKey: trimmed,
          bearerToken: _effectiveBearerToken,
          byok:
              hasLiveBackendCredentials
                  ? _ephemeralByok
                  : EphemeralByokStore(
                    keys: {
                      provider: [trimmed],
                    },
                  ),
        );
        if (verification.valid) {
          if (saveToServerVault) {
            final saved = await _api.saveVaultKey(
              baseUrl: _baseUrl,
              provider: provider,
              apiKey: trimmed,
              label: label,
              bearerToken: _effectiveBearerToken,
              byok: _ephemeralByok,
            );
            _vaultKeys = [saved, ..._vaultKeys];
          } else {
            setEphemeralKey(provider, trimmed);
          }
          notifyListeners();
        }
        return verification;
      } catch (e) {
        if (!_useShowcaseFallback) {
          return (
            valid: false,
            latencyMs: 0,
            model: provider.defaultModel,
            error: e.toString(),
          );
        }
      }
    }

    if (saveToServerVault) {
      final masked =
          '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 3)}';
      _vaultKeys = [
        VaultByokKey(
          keyId: 'vlt-${DateTime.now().millisecondsSinceEpoch}',
          provider: provider,
          maskedKey: masked,
          label:
              label?.trim().isNotEmpty == true ? label!.trim() : 'Personal Key',
          defaultModel: provider.defaultModel,
          createdAt: DateTime.now(),
        ),
        ..._vaultKeys,
      ];
    } else {
      setEphemeralKey(provider, trimmed);
    }
    notifyListeners();
    return (
      valid: true,
      latencyMs: 31,
      model: provider.defaultModel,
      error: null,
    );
  }

  Future<void> removeVaultKey(String keyId) async {
    if (_backendOnline && hasLiveBackendCredentials) {
      try {
        await _api.deleteVaultKey(
          baseUrl: _baseUrl,
          keyId: keyId,
          bearerToken: _effectiveBearerToken,
          byok: _ephemeralByok,
        );
      } catch (_) {}
    }
    _vaultKeys = _vaultKeys.where((k) => k.keyId != keyId).toList();
    notifyListeners();
  }

  @override
  void dispose() {
    _runPollTimer?.cancel();
    super.dispose();
  }
}
