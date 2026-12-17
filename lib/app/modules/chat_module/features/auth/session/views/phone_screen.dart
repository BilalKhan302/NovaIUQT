import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../../../core/errors/app_failure.dart';
import '../../../../../../core/errors/failure_message.dart';
import '../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../core/routing/app_routes.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/utils/validators.dart';
import '../models/auth_countries.dart';
import '../viewmodels/auth_form_controller.dart';
import '../viewmodels/session_controller.dart';
import '../../../notifications/viewmodels/push_controller.dart';
import '../viewmodels/country_catalog_controller.dart';
import 'widgets/auth_gradient_button.dart';
import 'widgets/auth_gradient_header.dart';
import 'widgets/auth_notice.dart';
import 'widgets/auth_rich_heading.dart';
import 'widgets/auth_terms_consent.dart';
import 'widgets/country_picker_sheet.dart';
import 'widgets/phone_number_field.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({this.register = false, this.accountCreated = false, super.key});

  final bool register;
  final bool accountCreated;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _loginPhone = TextEditingController();
  final _registerPhone = TextEditingController();
  var _country = AuthCountries.pakistan;
  var _accepted = false;

  TextEditingController get _phone =>
      widget.register ? _registerPhone : _loginPhone;

  @override
  void initState() {
    super.initState();
    final pending = ref.read(authFormProvider).pending;
    if (pending != null) {
      _country = AuthCountries.resolve(pending.countryCode);
    }
    if (widget.accountCreated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showAuthNotice(context, context.l10n.authRegistered, success: true);
      });
    }
    if (ref.read(sessionNoticeProvider) == SessionNotice.replaced) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(sessionNoticeProvider.notifier).clear();
        showAuthNotice(context, context.l10n.sessionReplaced);
      });
    }
  }

  @override
  void didUpdateWidget(PhoneScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.register == widget.register) return;
    if (oldWidget.register) {
      _registerPhone.clear();
    } else {
      _loginPhone.clear();
    }
    setState(() => _accepted = false);
  }

  @override
  void dispose() {
    _loginPhone.dispose();
    _registerPhone.dispose();
    super.dispose();
  }

  Future<void> _pickCountry(List<AuthCountry> countries) async {
    final picked = await showAuthCountryPicker(context, _country, countries);
    if (picked == null || !mounted) return;
    setState(() => _country = picked);
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final raw = _phone.text.trim();
    if (raw.isEmpty || Validators.normalizePhone(raw).isEmpty) {
      showAuthNotice(context, l10n.authPhoneRequired);
      return;
    }
    final catalog = ref.read(countryCatalogProvider);
    final failure = catalog.error;
    if (failure is AppFailure) {
      showAuthNotice(context, failureMessage(l10n, failure));
      return;
    }
    final countries = catalog.value ?? const <AuthCountry>[];
    if (countries.isEmpty) {
      showAuthNotice(context, l10n.commonLoading);
      return;
    }
    final country = AuthCountries.match(countries, _country);
    if (!Validators.isCountryCode(country.dialCode) ||
        !AuthCountries.isValidNumber(country, raw)) {
      showAuthNotice(context, l10n.authPhoneInvalid);
      return;
    }
    if (widget.register && !_accepted) {
      showAuthNotice(context, l10n.authTermsRequired);
      return;
    }
    final result = await ref
        .read(authFormProvider.notifier)
        .start(
          register: widget.register,
          phone: raw,
          countryCode: country.dialCode,
        );
    if (!mounted) return;
    if (result == AuthStepResult.needsLoginCode) {
      showAuthNotice(context, l10n.authCodeSent, success: true);
    }
    if (result == AuthStepResult.needsLoginCode ||
        result == AuthStepResult.sessionKept) {
      _phone.clear();
      context.push(AppRoutes.otp);
    }
  }

  void _switchMode() {
    if (widget.register) {
      context.go(AppRoutes.phone);
      return;
    }
    context.go('${AppRoutes.phone}?mode=register');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = ref.watch(authFormProvider.select((form) => form.isBusy));
    final catalog = ref.watch(countryCatalogProvider);
    final countries = catalog.value ?? const <AuthCountry>[];
    final country = countries.isEmpty
        ? _country
        : AuthCountries.match(countries, _country);
    ref.listen(countryCatalogProvider, (previous, next) {
      if (!next.hasError || next.error == previous?.error) return;
      final error = next.error;
      if (error is AppFailure) {
        showAuthNotice(context, failureMessage(l10n, error));
      }
    });
    ref.listen(authFormProvider, (previous, next) {
      final failure = next.failure;
      if (failure != null && failure != previous?.failure) {
        showAuthNotice(context, failureMessage(l10n, failure));
      }
    });

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final termsBottom = keyboardOpen
        ? 12.h
        : MediaQuery.paddingOf(context).bottom + 30.h;
    return AuthScaffold(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                AuthRichHeading(
                  leading: widget.register
                      ? l10n.authCreateWord
                      : l10n.authWelcomeWord,
                  accent: widget.register
                      ? l10n.authAccountWord
                      : l10n.authBackWord,
                ),
                SizedBox(height: 8.h),
                Text(
                  widget.register
                      ? l10n.authRegisterSubtitle
                      : l10n.authLoginSubtitle,
                  style: TextStyle(
                    color: AppColors.inkMuted,
                    fontSize: 15.sp,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 28.h),
                PhoneNumberField(
                  country: country,
                  controller: _phone,
                  enabled: !busy,
                  loading: catalog.isLoading,
                  onPickCountry: () {
                    if (catalog.isLoading) return;
                    if (catalog.hasError || countries.isEmpty) {
                      ref.invalidate(countryCatalogProvider);
                      return;
                    }
                    _pickCountry(countries);
                  },
                ),
                SizedBox(height: 22.h),
                AuthGradientButton(
                  label: l10n.authContinue,
                  loading: busy,
                  onPressed: busy ? null : _submit,
                ),
                SizedBox(height: 16.h),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.register
                            ? '${l10n.authHaveAccount} '
                            : '${l10n.authNoAccount} ',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      GestureDetector(
                        onTap: busy ? null : _switchMode,
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) {
                            return AppColors.brandGradientHorizontal
                                .createShader(bounds);
                          },
                          child: Text(
                            widget.register
                                ? l10n.authSwitchToLogin
                                : l10n.authSwitchToRegister,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.register)
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, termsBottom),
              child: AuthTermsConsent(
                value: _accepted,
                onChanged: busy
                    ? (_) {}
                    : (value) {
                        setState(() => _accepted = value);
                        if (!value) return;
                        unawaited(
                          ref
                              .read(pushControllerProvider.notifier)
                              .onPrivacyAccepted(),
                        );
                      },
              ),
            ),
        ],
      ),
    );
  }
}
