import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_client.dart';
import '../../supply_chain/presentation/supply_chain_app_shell.dart';

class DemoAccount {
  const DemoAccount({
    required this.name,
    required this.email,
    required this.phone,
    required this.organization,
    required this.role,
    required this.password,
  });

  final String name;
  final String email;
  final String phone;
  final String organization;
  final String role;
  final String password;
}

final List<DemoAccount> demoAccounts = [
  const DemoAccount(
    name: 'Operations Admin',
    email: 'operations@supplysync.co.ke',
    phone: '+254700100200',
    organization: 'SupplySync SCM',
    role: 'Operations Admin',
    password: 'SupplySync@2026',
  ),
];

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'operations@supplysync.co.ke');
  final _passwordController = TextEditingController(text: 'SupplySync@2026');
  String _role = 'Operations Admin';
  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(title: const Text('Staff Login')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _AuthHero(
            title: 'Welcome back',
            body: 'Sign in as supplier, retailer, warehouse officer, or operations admin.',
          ),
          const SizedBox(height: 18),
          Form(
            key: _formKey,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputDecoration('Work email', Icons.alternate_email),
                    validator: (value) => (value == null || !value.contains('@')) ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: _inputDecoration('Password', Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      ),
                    ),
                    validator: (value) => (value == null || value.length < 8) ? 'Password must be at least 8 characters' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: _inputDecoration('Access role', Icons.badge_outlined),
                    items: const [
                      DropdownMenuItem(value: 'Operations Admin', child: Text('Operations Admin')),
                      DropdownMenuItem(value: 'Supplier', child: Text('Supplier')),
                      DropdownMenuItem(value: 'Retailer', child: Text('Retailer')),
                      DropdownMenuItem(value: 'Warehouse Officer', child: Text('Warehouse Officer')),
                    ],
                    onChanged: (value) => setState(() => _role = value ?? _role),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF68B1E),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _submitting ? null : _submitLogin,
                      child: Text(_submitting ? 'Signing In...' : 'Continue to Dashboard'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _showMessage('Password reset instructions sent.'),
                    child: const Text('Forgot password?'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Need a new supplier or retailer account?',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: _openRegisterPage,
                  child: const Text('Register'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openRegisterPage() async {
    final account = await Navigator.of(context).push<DemoAccount>(
      MaterialPageRoute<DemoAccount>(
        builder: (_) => const RegisterPage(),
      ),
    );

    if (account == null) return;

    setState(() {
      _emailController.text = account.email;
      _passwordController.text = account.password;
      _role = account.role;
    });

    _showMessage('Account created and signed in as ${account.name}.');
  }

  void _submitLogin() {
    _submitLoginAsync();
  }

  Future<void> _submitLoginAsync() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final api = context.read<ApiClient>();
      final response = await api.post(
        '/scm/auth/login',
        data: {
          'email': _emailController.text.trim().toLowerCase(),
          'password': _passwordController.text,
          'role': _role,
        },
      );

      final user = response.data['data']['user'] as Map<String, dynamic>;
      _showMessage('Welcome ${user['name']}. Dashboard access granted.');
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const SupplyChainAppShell(),
          ),
        );
      }
    } catch (_) {
      _showMessage('Login failed. Check that the backend is running and credentials are correct.');
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyController = TextEditingController();
  final _passwordController = TextEditingController();
  String _role = 'Retailer';
  bool _obscurePassword = true;
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _companyController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(title: const Text('Register Staff Account')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _AuthHero(
            title: 'Create a new account',
            body: 'Register supplier, retailer, or warehouse staff with role-based access to operations.',
          ),
          const SizedBox(height: 18),
          Form(
            key: _formKey,
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: _inputDecoration('Full name', Icons.person_outline),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter full name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _inputDecoration('Email', Icons.email_outlined),
                    validator: (value) => (value == null || !value.contains('@')) ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _inputDecoration('Phone number', Icons.phone_outlined),
                    validator: (value) => (value == null || value.length < 10) ? 'Enter a valid phone number' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _companyController,
                    decoration: _inputDecoration('Company / Store / Supplier', Icons.apartment_outlined),
                    validator: (value) => (value == null || value.trim().isEmpty) ? 'Enter organization name' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: _inputDecoration('Account type', Icons.group_outlined),
                    items: const [
                      DropdownMenuItem(value: 'Retailer', child: Text('Retailer')),
                      DropdownMenuItem(value: 'Supplier', child: Text('Supplier')),
                      DropdownMenuItem(value: 'Warehouse Officer', child: Text('Warehouse Officer')),
                    ],
                    onChanged: (value) => setState(() => _role = value ?? _role),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: _inputDecoration('Create password', Icons.lock_outline).copyWith(
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      ),
                    ),
                    validator: (value) => (value == null || value.length < 8) ? 'Password must be at least 8 characters' : null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _submitting ? null : _submitRegistration,
                      child: Text(_submitting ? 'Creating Account...' : 'Create Account'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _submitRegistration() {
    _submitRegistrationAsync();
  }

  Future<void> _submitRegistrationAsync() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      final email = _emailController.text.trim().toLowerCase();
      final api = context.read<ApiClient>();
      await api.post(
        '/scm/auth/register',
        data: {
          'name': _nameController.text.trim(),
          'email': email,
          'phone': _phoneController.text.trim(),
          'organization': _companyController.text.trim(),
          'role': _role,
          'password': _passwordController.text,
        },
      );

      final account = DemoAccount(
        name: _nameController.text.trim(),
        email: email,
        phone: _phoneController.text.trim(),
        organization: _companyController.text.trim(),
        role: _role,
        password: _passwordController.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop(account);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration failed. Check backend connection or duplicate email.')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF68B1E), Color(0xFF264653)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(body, style: const TextStyle(color: Colors.white70, height: 1.4)),
        ],
      ),
    );
  }
}
