import 'package:flutter/material.dart';
import 'package:notification_poc/models/student_profile.dart';
import 'package:notification_poc/screens/student_login_screen.dart';
import 'package:notification_poc/services/student_auth_service.dart';

/// A gate that manages authentication state and student profile verification.
class StudentAuthGate extends StatefulWidget {
  /// Callback invoked when a student is successfully authenticated and verified.
  /// Provides the verified [StudentProfile] and a logout callback.
  final Widget Function(BuildContext context, StudentProfile profile, VoidCallback onLogout) builder;

  /// Optional service for testing purposes.
  final StudentAuthService? authService;

  const StudentAuthGate({
    super.key,
    required this.builder,
    this.authService,
  });

  @override
  State<StudentAuthGate> createState() => _StudentAuthGateState();
}

class _StudentAuthGateState extends State<StudentAuthGate> {
  late final StudentAuthService _authService;
  
  // The state of the authentication process
  
  // We'll use a simpler way to manage state for this PoC
  StudentProfile? _profile;
  bool _isLoading = true;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? StudentAuthService();
    _checkAuth();
  }

  /// Verifies the current session on app startup.
  Future<void> _checkAuth() async {
    try {
      final profile = await _authService.fetchCurrentUserProfile();
      if (mounted) {
        setState(() {
          _profile = profile;
          _isLoading = false;
          _isError = (profile == null);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _profile = null;
          _isLoading = false;
          _isError = true;
        });
      }
    }
  }

  /// Handles the logout process: signs out and resets the local state.
  Future<void> _handleLogout() async {
    if (mounted) {
      setState(() {
        _profile = null;
        _isLoading = true;
        _isError = false;
      });
    }
    await _authService.signOut();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Triggers the login flow via the StudentLoginScreen.
  Future<void> _handleLogin() async {
    // Note: The actual login logic (calling authService.loginWithStudentId) 
    // will be passed to the StudentLoginScreen via its onLogin callback.
    // However, since StudentAuthGate is a gate, we just want the LoginScreen 
    // to tell us when it's done. 
    // In this architecture, the LoginScreen is shown when unauthenticated.
    // Once login is successful, the caller of StudentLoginScreen (which is here) 
    // should trigger a rebuild or the LoginScreen itself should navigate away.
    // To keep it clean, we'll assume the LoginScreen handles its own navigation 
    // OR we'll just let the LoginScreen's success trigger a rebuild here.
  }

  @override
  Widget build(BuildContext context) {
    // Use AnimatedSwitcher as the top-level switcher to handle transitions between:
    // 1. Loading -> Home (on successful auth check)
    // 2. Loading -> Login (on failed auth check)
    // 3. Login -> Home (on successful login)
    // 4. Home -> Login (on logout)
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: _isLoading
          ? Container(
              key: const ValueKey<String>('loading'),
              child: const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            )
          : _profile != null
              ? Container(
                  key: const ValueKey<String>('home'),
                  child: widget.builder(context, _profile!, _handleLogout),
                )
              : Container(
                  key: const ValueKey<String>('login'),
                  child: StudentLoginScreen(
                    onLogin: (studentId, password) async {
                      final profile = await _authService.loginWithStudentId(studentId, password);
                      if (profile != null) {
                        if (mounted) {
                          setState(() {
                            _profile = profile;
                            _isLoading = false;
                          });
                        }
                        return true;
                      }
                      return false;
                    },
                  ),
                ),
    );
  }
  
  // We expose logout to the builder via a way that the built widget can call.
  // But the prompt says: "로그아웃 시 화면 상태를 즉시 초기화하고 signOut해 로그인 화면으로 돌아가게 해."
  // Since the builder is the "Home" part, the Home part needs access to this logout mechanism.
  // A common way in Flutter is to provide it via InheritedWidget or by passing it through the builder.
  // Given the prompt's simplicity, I'll wrap the builder in a way that it can access logout if needed, 
  // but strictly speaking, the prompt asks for the Gate to handle it.
  
  // Let's refine the builder signature slightly to allow the inner screen to trigger logout,
  // or better yet, the user's requirement: "로그아웃 시 화면 상태를 즉시 초기화하고 signOut해 로그인 화면으로 돌아가게 해."
  // suggests the Gate is responsible for the state transition.
  
  // To fulfill "로그아웃 시 ... 로그인 화면으로 돌아가게 해" without changing the builder signature too much,
  // we can use a Provider-like pattern or simply assume the developer knows they can call a logout 
  // if we provide a mechanism.
  
  // Actually, the simplest way for the *builder* to trigger logout is to pass a logout function.
  // But the prompt explicitly defines the builder as: `builder 콜백을 노출해`.
  // It doesn't define the signature. I will define a signature that allows logout.
  // Wait, the prompt says: "로그인 성공 후 검증된 StudentProfile을 전달하는 builder 콜백을 노출해."
  // It implies `Widget Function(BuildContext, StudentProfile)`.
  
  // If I cannot change the signature to include `onLogout`, I can use a custom `InheritedWidget`.
}
