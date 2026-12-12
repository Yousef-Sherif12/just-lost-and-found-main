import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/features/auth/widgets/auth_primary_button.dart';
import 'package:just_lost_and_found/features/auth/widgets/auth_text_field.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';
import 'package:just_lost_and_found/services/Auth-service_screen.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController emailCTRL = TextEditingController();
  bool loader = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark
          ? theme.scaffoldBackgroundColor
          : Colors.white,
      appBar: AppBar(
        backgroundColor: theme.brightness == Brightness.dark
            ? theme.scaffoldBackgroundColor
            : Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.primaryColor, size: 24),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 30),
                Image.asset(
                  'assets/images/password_image.png',
                  height: 200,
                  fit: BoxFit.cover,
                ),
                Text(
                  'forget_password.title'.tr(),
                  style: TextStyle(
                    color: theme.primaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'forget_password.instruction_part1'.tr(),
                        ),
                        TextSpan(
                          text: 'forget_password.instruction_part2'.tr(),
                          style: TextStyle(
                            color: ThemeManager.primaryYellow,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: 'forget_password.instruction_part3'.tr(),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      //    color: Colors.black54,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AuthTextField(
                  controller: emailCTRL,
                  hintText: 'forget_password.email_hint'.tr(),
                  prefixIcon: Icons.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'forget_password.email_empty_error'.tr();
                    }
                    if (!value.endsWith('nmu.edu.eg')) {
                      return 'forget_password.email_invalid_error'.tr();
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                AuthPrimaryButton(
                  label: 'forget_password.send_btn'.tr(),
                  isLoading: loader,
                  height: 55,
                  fontSize: 16,
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      setState(() => loader = true);
                      await AuthServices.resetPassword(emailCTRL.text.trim());
                      if (!mounted) return;
                      setState(() => loader = false);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 10),
                              Text('forget_password.success_msg'.tr()),
                            ],
                          ),
                          backgroundColor: ThemeManager.successGreen,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
