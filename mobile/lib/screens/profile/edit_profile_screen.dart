import 'package:flutter/material.dart';

import '../../core/services/api_client.dart';
import '../../core/state/app_state.dart';
import '../../core/utils/app_localizations.dart';
import '../../core/utils/validators.dart';
import '../../widgets/common_widgets.dart';

/// Updates the signed-in student's account details through `PATCH /api/profile`.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _studentId;
  late final TextEditingController _university;

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = AppScope.of(context, listen: false).user;

    _name = TextEditingController(text: user?.name ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _studentId = TextEditingController(text: user?.studentId ?? '');
    _university = TextEditingController(text: user?.university ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _studentId.dispose();
    _university.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await AppScope.of(context, listen: false).updateProfile({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'student_id': _studentId.text.trim(),
        'university': _university.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).savedSuccessfully)),
      );

      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.errorFor('email') ?? error.errorFor('name') ?? error.message;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.editProfile)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  ErrorBanner(message: _error!),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _name,
                  enabled: !_loading,
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Validators.name(value, l10n),
                  decoration: InputDecoration(
                    labelText: l10n.name,
                    prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  enabled: !_loading,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => Validators.email(value, l10n),
                  decoration: InputDecoration(
                    labelText: l10n.email,
                    prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phone,
                  enabled: !_loading,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: '${l10n.phone} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _studentId,
                  enabled: !_loading,
                  decoration: InputDecoration(
                    labelText: '${l10n.studentId} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _university,
                  enabled: !_loading,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: '${l10n.university} (${l10n.optional})',
                    prefixIcon: const Icon(Icons.school_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 26),
                PrimaryButton(
                  label: l10n.save,
                  isLoading: _loading,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}