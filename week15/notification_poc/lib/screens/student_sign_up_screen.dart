import 'package:flutter/material.dart';
import 'package:notification_poc/services/student_auth_service.dart';

class StudentSignUpScreen extends StatefulWidget {
  const StudentSignUpScreen({super.key});

  @override
  State<StudentSignUpScreen> createState() => _StudentSignUpScreenState();
}

class _StudentSignUpScreenState extends State<StudentSignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _studentIdController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final authService = StudentAuthService();
      
      // 로딩 표시
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        final success = await authService.signUpWithStrictCleanup(
          name: _nameController.text,
          studentId: _studentIdController.text,
          department: _departmentController.text,
          password: _passwordController.text,
        );

        if (!mounted) return;
        Navigator.pop(context); // 로딩 창 닫기

        if (success) {
          await authService.signOut();
          if (mounted) {
            final bool isLoggedOut = authService.currentUser == null;
            if (isLoggedOut) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('회원가입이 완료됐어요. 등록한 학번과 비밀번호로 로그인해 주세요.')),
              );
              Navigator.pop(context); // 로그인 화면으로 돌아가기 (이전 화면이 로그인 화면이라고 가정)
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('계정은 생성됐지만 로그인 화면으로 돌아가지 못했습니다.')),
              );
            }
          }
        } else {
          // 삭제에 성공하여 false를 반환한 경우
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('계정 생성 중 오류가 발생하여 정리되었습니다. 다시 시도해주세요.')),
            );
          }
        }
      } on ProfileStorageException catch (e) {
        if (!mounted) return;
        Navigator.pop(context); // 로딩 창 닫기
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('치명적 오류: ${e.message}')),
          );
        }
      } catch (e) {
        if (!mounted) return;
        Navigator.pop(context); // 로딩 창 닫기
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('가입 중 알 수 없는 오류가 발생했습니다.')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('학생 회원가입'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: '이름'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '이름을 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _studentIdController,
                decoration: const InputDecoration(labelText: '학번 (숫자만)'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '학번을 입력해주세요.';
                  }
                  if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                    return '학번은 숫자로만 구성되어야 합니다.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _departmentController,
                decoration: const InputDecoration(labelText: '학과'),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '학과를 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: '비밀번호'),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '비밀번호를 입력해주세요.';
                  }
                  if (value.length < 6) {
                    return '비밀번호는 최소 6자 이상이어야 합니다.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmPasswordController,
                decoration: const InputDecoration(labelText: '비밀번호 확인'),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return '비밀번호 확인을 위해 다시 입력해주세요.';
                  }
                  if (value != _passwordController.text) {
                    return '비밀번호가 일치하지 않습니다.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _submitForm,
                child: const Text('회원가입'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
