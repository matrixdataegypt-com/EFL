import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/l10n/efl_strings.dart';
import '../core/network/api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class AppSettings {
  final String language; // 'en' | 'ar'
  final ThemeMode themeMode;

  const AppSettings({this.language = 'en', this.themeMode = ThemeMode.light});

  bool get isArabic => language == 'ar';
  bool get isDark => themeMode == ThemeMode.dark;
  EflStrings get strings => EflStrings(language);

  AppSettings copyWith({String? language, ThemeMode? themeMode}) => AppSettings(
        language: language ?? this.language,
        themeMode: themeMode ?? this.themeMode,
      );
}

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  AppSettingsNotifier() : super(const AppSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString('efl_lang') ?? 'en';
    final dark = prefs.getBool('efl_dark') ?? false;
    state = AppSettings(
      language: lang,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    );
  }

  Future<void> toggleLanguage() async {
    final next = state.language == 'en' ? 'ar' : 'en';
    state = state.copyWith(language: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('efl_lang', next);
  }

  Future<void> toggleTheme() async {
    final next = state.isDark ? ThemeMode.light : ThemeMode.dark;
    state = state.copyWith(themeMode: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('efl_dark', next == ThemeMode.dark);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettings>((ref) => AppSettingsNotifier());

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final bool hasTeam;
  final Map<String, dynamic>? user;
  final String? error;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.hasTeam = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    bool? hasTeam,
    Map<String, dynamic>? user,
    String? error,
  }) =>
      AuthState(
        isLoading: isLoading ?? this.isLoading,
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        hasTeam: hasTeam ?? this.hasTeam,
        user: user ?? this.user,
        error: error,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._api) : super(const AuthState());

  final ApiClient _api;

  Future<void> restoreSession() async {
    final token = await _api.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(isAuthenticated: false);
      return;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _api.get('/auth/me') as Map<String, dynamic>;
      state = AuthState(
        isAuthenticated: true,
        hasTeam: data['hasTeam'] == true,
        user: data,
      );
    } catch (_) {
      await _api.clearToken();
      state = const AuthState(isAuthenticated: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _api.post('/auth/login', body: {'email': email, 'password': password})
          as Map<String, dynamic>;
      await _api.saveToken(data['token'] as String);
      final user = data['user'] as Map<String, dynamic>;
      state = AuthState(
        isAuthenticated: true,
        hasTeam: user['hasTeam'] == true,
        user: user,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
      return false;
    }
  }

  Future<Map<String, dynamic>?> register({
    String? fullName,
    String? firstName,
    String? lastName,
    String? username,
    required String email,
    String? phone,
    required String password,
    String? countryId,
    String? governorateId,
    String? areaId,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final data = await _api.post('/auth/register', body: {
        if (fullName != null && fullName.isNotEmpty) 'fullName': fullName,
        if (firstName != null && firstName.isNotEmpty) 'firstName': firstName,
        if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
        if (username != null && username.isNotEmpty) 'username': username,
        'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'password': password,
        if (countryId != null) 'countryId': countryId,
        if (governorateId != null) 'governorateId': governorateId,
        if (areaId != null) 'areaId': areaId,
      }) as Map<String, dynamic>;
      await _api.saveToken(data['token'] as String);
      final user = data['user'] as Map<String, dynamic>;
      state = AuthState(
        isAuthenticated: true,
        hasTeam: false,
        user: user,
      );
      return data;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
      return null;
    }
  }

  Future<bool> verifyOtp(String email, String otp) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.post('/auth/verify-otp', body: {'email': email, 'otp': otp});
      state = state.copyWith(isLoading: false);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
      return false;
    }
  }

  void markTeamConfirmed() {
    state = state.copyWith(hasTeam: true);
  }

  Future<void> logout() async {
    await _api.clearToken();
    state = const AuthState(isAuthenticated: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(apiClientProvider)),
);
