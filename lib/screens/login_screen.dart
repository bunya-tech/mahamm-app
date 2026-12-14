import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/app_config.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().signIn(_email.text, _password.text);
    } catch (e) {
      final st = context.read<AppState>();
      setState(() => _error = (st.lastError ?? e.toString()).replaceFirst('ApiException: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _quickAdmin() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().quickAdminSignIn();
    } catch (e) {
      final st = context.read<AppState>();
      setState(() => _error = (st.lastError ?? e.toString()).replaceFirst('ApiException: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 132),
                  const SizedBox(height: 10),
                  const Text('مهامّ', style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                    letterSpacing: 1,
                  )),
                  const SizedBox(height: 6),
                  const Text('إدارة المشاريع والتاسكات', style: AppText.bodyDim),
                  const SizedBox(height: 30),
                  GlassCard(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                    radius: 30,
                    child: AutofillGroup(
                      child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('تسجيل الدخول', style: AppText.h2),
                          const SizedBox(height: 4),
                          const Text('ادخل ببيانات الحساب اللي عمله لك الأدمن', style: AppText.caption),
                          if (context.watch<AppState>().sessionExpired) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              decoration: BoxDecoration(
                                color: AppColors.amber.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.amber.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.lock_clock_rounded, size: 18, color: AppColors.amber),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text('الجلسة انتهت، سجل دخول تاني.',
                                        style: AppText.bodyDim.copyWith(color: AppColors.amber)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            textDirection: TextDirection.ltr,
                            autofillHints: const [AutofillHints.email, AutofillHints.username],
                            enableInteractiveSelection: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            style: AppText.body,
                            decoration: InputDecoration(
                              hintText: 'الإيميل',
                              prefixIcon: const Icon(Icons.alternate_email_rounded, size: 19, color: AppColors.textFaint),
                              suffixIcon: _PasteButton(
                                onPaste: (t) => setState(() {
                                  _email.text = t.trim();
                                  _email.selection = TextSelection.collapsed(offset: _email.text.length);
                                }),
                              ),
                            ),
                            validator: (v) => (v == null || !v.contains('@')) ? 'اكتب إيميل صحيح' : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            enableInteractiveSelection: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            style: AppText.body,
                            decoration: InputDecoration(
                              hintText: 'كلمة المرور',
                              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19, color: AppColors.textFaint),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _PasteButton(
                                    onPaste: (t) => setState(() {
                                      _password.text = t;
                                      _password.selection =
                                          TextSelection.collapsed(offset: _password.text.length);
                                    }),
                                  ),
                                  IconButton(
                                    tooltip: _obscure ? 'إظهار الباسورد' : 'إخفاء الباسورد',
                                    onPressed: () => setState(() => _obscure = !_obscure),
                                    icon: Icon(
                                      _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                      size: 19,
                                      color: AppColors.textFaint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 6) ? 'الباسورد قصير' : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.rose.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.rose.withValues(alpha: 0.35)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline_rounded, size: 17, color: AppColors.rose),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(_error!, style: AppText.caption.copyWith(color: AppColors.rose)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          PillButton(
                            label: 'دخول',
                            icon: Icons.login_rounded,
                            loading: _busy,
                            onTap: _busy ? null : _submit,
                          ),
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: _busy ? null : _quickAdmin,
                            icon: const Icon(Icons.bolt_rounded, size: 16, color: AppColors.violet),
                            label: const Text('دخول سريع كأدمن',
                                style: TextStyle(
                                    fontFamily: 'IBM Plex Sans Arabic',
                                    fontSize: 12.5,
                                    color: AppColors.violet,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text('الإصدار ${AppConfig.appVersion}', style: AppText.caption),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// زرار لصق صريح جانب الخانة — بعض لوحات المفاتيح ما بتظهرش قائمة اللصق بالضغط المطول.
class _PasteButton extends StatelessWidget {
  final void Function(String) onPaste;
  const _PasteButton({required this.onPaste});

  Future<void> _paste(BuildContext context) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('مفيش نص في الحافظة', style: TextStyle(fontFamily: 'IBM Plex Sans Arabic')),
          behavior: SnackBarBehavior.floating,
        ));
      }
      return;
    }
    onPaste(text);
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'لصق',
      onPressed: () => _paste(context),
      icon: const Icon(Icons.content_paste_rounded, size: 18, color: AppColors.textFaint),
    );
  }
}
