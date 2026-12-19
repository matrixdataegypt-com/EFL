import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class WelcomeAuthScreen extends ConsumerStatefulWidget {
  const WelcomeAuthScreen({super.key});

  @override
  ConsumerState<WelcomeAuthScreen> createState() => _WelcomeAuthScreenState();
}

class _WelcomeAuthScreenState extends ConsumerState<WelcomeAuthScreen> {
  int _tabIndex = 0; // 0 = Register, 1 = Login, 2 = Verify OTP
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _statusMsg;

  // Regional Wars cascading location selection
  List<dynamic> _countries = [];
  List<dynamic> _governorates = [];
  List<dynamic> _areas = [];
  String? _countryId;
  String? _governorateId;
  String? _areaId;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _usernameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    try {
      final res = await ref.read(apiClientProvider).get('/regional/countries');
      final list = (res as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _countries = list;
        if (list.isNotEmpty) {
          _countryId = list.first['id']?.toString();
        }
      });
      if (_countryId != null) _loadGovernorates(_countryId!);
    } catch (_) {
      // Backend might be offline; form still validates safely
    }
  }

  Future<void> _loadGovernorates(String countryId) async {
    try {
      final res = await ref.read(apiClientProvider).get(
        '/regional/governorates',
        query: {'countryId': countryId},
      );
      final list = (res as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _governorates = list;
        _governorateId = list.isNotEmpty ? list.first['id']?.toString() : null;
        _areas = [];
        _areaId = null;
      });
      if (_governorateId != null) _loadAreas(_governorateId!);
    } catch (_) {}
  }

  Future<void> _loadAreas(String govId) async {
    try {
      final res = await ref.read(apiClientProvider).get(
        '/regional/areas',
        query: {'governorateId': govId},
      );
      final list = (res as List?) ?? [];
      if (!mounted) return;
      setState(() {
        _areas = list;
        _areaId = list.isNotEmpty ? list.first['id']?.toString() : null;
      });
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _statusMsg = null);
    final auth = ref.read(authProvider.notifier);

    if (_tabIndex == 0) {
      if (_passCtrl.text != _confirmPassCtrl.text) {
        setState(() => _statusMsg = 'Passwords do not match.');
        return;
      }
      final res = await auth.register(
        firstName: _firstNameCtrl.text.trim(),
        lastName: _lastNameCtrl.text.trim(),
        username: _usernameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _passCtrl.text,
        countryId: _countryId,
        governorateId: _governorateId,
        areaId: _areaId,
      );
      if (res != null && mounted) {
        final devOtp = res['devOtp'];
        if (devOtp != null) _otpCtrl.text = devOtp.toString();
        context.go('/onboarding');
      }
    } else if (_tabIndex == 1) {
      final ok = await auth.login(_emailCtrl.text.trim(), _passCtrl.text);
      if (ok && mounted) {
        final state = ref.read(authProvider);
        context.go(state.hasTeam ? '/home' : '/onboarding');
      }
    } else {
      final ok = await auth.verifyOtp(_emailCtrl.text.trim(), _otpCtrl.text.trim());
      if (ok && mounted) {
        setState(() => _statusMsg = 'Account verified successfully.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final s = settings.strings;
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: settings.isDark ? EflColors.navyDark : EflColors.navy,
            padding: const EdgeInsets.only(bottom: 20),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const EflAppBar(showBell: false),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.heroTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.heroSubtitle,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  EflSegmentedTabs(
                    tabs: [s.register, s.login, s.verifyOtp],
                    selectedIndex: _tabIndex,
                    onChanged: (i) => setState(() {
                      _tabIndex = i;
                      _statusMsg = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_tabIndex == 0) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _label(s.tr('First Name', 'الاسم الأول')),
                                        TextFormField(
                                          controller: _firstNameCtrl,
                                          decoration: const InputDecoration(hintText: 'Karim'),
                                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _label(s.tr('Last Name', 'الاسم الأخير')),
                                        TextFormField(
                                          controller: _lastNameCtrl,
                                          decoration: const InputDecoration(hintText: 'Mansour'),
                                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _label(s.tr('Username', 'اسم المستخدم')),
                              TextFormField(
                                controller: _usernameCtrl,
                                decoration: const InputDecoration(hintText: 'karim_efl'),
                                validator: (v) => (v == null || v.trim().length < 3) ? 'Min 3 chars' : null,
                              ),
                              const SizedBox(height: 12),
                              if (_countries.isNotEmpty) ...[
                                _label(s.tr('Country (Regional Wars)', 'الدولة (حرب المناطق)')),
                                DropdownButtonFormField<String>(
                                  initialValue: _countryId,
                                  isExpanded: true,
                                  items: _countries
                                      .map((c) => DropdownMenuItem(
                                            value: c['id'].toString(),
                                            child: Text('${c['flagEmoji'] ?? ''} ${s.isAr ? c['nameAr'] : c['name']}'),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() => _countryId = v);
                                    _loadGovernorates(v);
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (_governorates.isNotEmpty) ...[
                                _label(s.tr('Governorate', 'المحافظة')),
                                DropdownButtonFormField<String>(
                                  initialValue: _governorateId,
                                  isExpanded: true,
                                  items: _governorates
                                      .map((g) => DropdownMenuItem(
                                            value: g['id'].toString(),
                                            child: Text(s.isAr ? g['nameAr'].toString() : g['name'].toString()),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() => _governorateId = v);
                                    _loadAreas(v);
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (_areas.isNotEmpty) ...[
                                _label(s.tr('Area / District', 'المنطقة / الحي')),
                                DropdownButtonFormField<String>(
                                  initialValue: _areaId,
                                  isExpanded: true,
                                  items: _areas
                                      .map((a) => DropdownMenuItem(
                                            value: a['id'].toString(),
                                            child: Text(s.isAr ? a['nameAr'].toString() : a['name'].toString()),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setState(() => _areaId = v),
                                ),
                                const SizedBox(height: 12),
                              ],
                              _label(s.mobileNumber),
                              TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(hintText: '+20 100 482 9104'),
                              ),
                              const SizedBox(height: 12),
                            ],
                            _label(s.emailAddress),
                            TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(hintText: 'manager@efl.eg'),
                              validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                            ),
                            if (_tabIndex != 2) ...[
                              const SizedBox(height: 12),
                              _label(s.password),
                              TextFormField(
                                controller: _passCtrl,
                                obscureText: true,
                                decoration: const InputDecoration(hintText: '••••••••'),
                                validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
                              ),
                            ],
                            if (_tabIndex == 0) ...[
                              const SizedBox(height: 12),
                              _label(s.tr('Confirm Password', 'تأكيد كلمة المرور')),
                              TextFormField(
                                controller: _confirmPassCtrl,
                                obscureText: true,
                                decoration: const InputDecoration(hintText: '••••••••'),
                                validator: (v) => (v == null || v.length < 6) ? 'Confirm password' : null,
                              ),
                            ],
                            if (_tabIndex == 2) ...[
                              const SizedBox(height: 12),
                              _label('OTP Code (6 digits)'),
                              TextFormField(
                                controller: _otpCtrl,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                decoration: const InputDecoration(hintText: '123456'),
                                validator: (v) => (v == null || v.length != 6) ? 'Enter 6-digit OTP' : null,
                              ),
                            ],
                            if (authState.error != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: EflColors.redSoft, borderRadius: BorderRadius.circular(10)),
                                child: Text(authState.error!, style: const TextStyle(color: EflColors.red, fontSize: 12.5)),
                              ),
                            ],
                            if (_statusMsg != null) ...[
                              const SizedBox(height: 12),
                              Text(_statusMsg!, style: const TextStyle(color: EflColors.red, fontWeight: FontWeight.w700)),
                            ],
                            const SizedBox(height: 18),
                            ElevatedButton(
                              onPressed: authState.isLoading ? null : _submit,
                              child: authState.isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : Text(
                                      _tabIndex == 0
                                          ? s.createAccount
                                          : _tabIndex == 1
                                              ? s.signIn
                                              : s.verifyOtp,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: () => context.push('/privacy-policy'),
                        child: Text(s.privacyPolicy),
                      ),
                      const Text('·'),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        onPressed: () => context.push('/about'),
                        child: Text(s.aboutEfl),
                      ),
                    ],
                  ),
                  const PoweredByMatrixWidget(padding: EdgeInsets.only(top: 4, bottom: 16)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      );
}
