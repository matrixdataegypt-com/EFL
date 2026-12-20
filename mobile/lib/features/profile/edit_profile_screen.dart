import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_avatar.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  String _borderStyle = 'gold';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    final profile = user?['profile'] as Map<String, dynamic>?;
    _nameCtrl.text = profile?['fullName']?.toString() ?? '';
    _bioCtrl.text = profile?['bio']?.toString() ?? '';
    _borderStyle = profile?['borderStyle']?.toString() ?? 'gold';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().length < 2) return;
    setState(() => _saving = true);
    try {
      await ref.read(apiClientProvider).patch('/users/me/profile', body: {
        'fullName': _nameCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'borderStyle': _borderStyle,
      });
      await ref.read(authProvider.notifier).restoreSession();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: EflColors.green, content: Text('Profile updated!')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removeAvatar() async {
    try {
      await ref.read(apiClientProvider).delete('/users/me/avatar');
      await ref.read(authProvider.notifier).restoreSession();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Avatar removed.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appSettingsProvider).strings;
    final isAr = s.isAr;
    final user = ref.watch(authProvider).user;
    final profile = user?['profile'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: EflAppBar(
        title: isAr ? 'تعديل الملف الشخصي' : 'Edit Profile',
        showBack: true,
        showBell: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                EFLAvatar(
                  avatarUrl: profile?['avatarUrl']?.toString(),
                  name: _nameCtrl.text.isEmpty ? 'EFL' : _nameCtrl.text,
                  size: 112,
                  borderStyle: _borderStyle,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _removeAvatar,
                  icon: const Icon(Icons.delete_outline, color: EflColors.red, size: 18),
                  label: Text(isAr ? 'إزالة الصورة' : 'Remove Picture', style: const TextStyle(color: EflColors.red)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(labelText: s.fullName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            decoration: InputDecoration(labelText: isAr ? 'نبذة عنك (Bio)' : 'Bio'),
          ),
          const SizedBox(height: 16),
          Text(isAr ? 'إطار الصورة الشخصية' : 'Avatar Border Style', style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['gold', 'red', 'emerald', 'navy'].map((style) {
              return ChoiceChip(
                label: Text(style.toUpperCase()),
                selected: _borderStyle == style,
                onSelected: (_) => setState(() => _borderStyle = style),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(isAr ? 'حفظ التغييرات' : 'Save Changes'),
          ),
        ],
      ),
    );
  }
}
