import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/firebase.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/store.dart';
import '../admin/admin_screen.dart';
import '../orders/orders_screen.dart';
import 'delivery_form.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _user = userDoc.snapshots();

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: AsyncView<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _user,
          builder: (context, snapshot) {
            final data = snapshot.data() ?? {};
            final name = (data['name'] ?? auth.currentUser?.displayName ?? '') as String;
            final email = auth.currentUser?.email ?? '';
            return ListView(padding: const EdgeInsets.all(16), children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: C.black,
                child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(color: C.white, fontSize: 32, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 10),
              Text(name, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
              Text(email, textAlign: TextAlign.center, style: const TextStyle(color: C.grey)),
              const SizedBox(height: 20),
              _tile(Icons.edit_outlined, 'Edit my details', () => _open(EditProfileScreen(data))),
              _tile(Icons.receipt_long_outlined, 'My orders', () => _open(const OrdersScreen())),
              _tile(
                  Icons.lock_reset,
                  'Change password',
                  () => runSafely(context, () => auth.sendPasswordResetEmail(email: email),
                      success: 'We emailed you a link to change your password')),
              if (data['isAdmin'] == true)
                _tile(Icons.admin_panel_settings_outlined, 'Admin panel', () => _open(const AdminScreen())),
              _tile(Icons.logout, 'Log out', auth.signOut),
            ]);
          },
        ),
      );

  Widget _tile(IconData icon, String title, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Card(
          child: ListTile(
              leading: Icon(icon, color: C.red),
              title: Text(title),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTap),
        ),
      );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen(this.data, {super.key});
  final Map<String, dynamic> data;
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _info = DeliveryInfo();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _info.fill(widget.data);
  }

  @override
  void dispose() {
    _info.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await userDoc.update(_info.toMap());
      await auth.currentUser?.updateDisplayName(_info.name.text.trim());
      if (!mounted) return;
      showMessage(context, 'Details saved');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        showMessage(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My details')),
        body: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              DeliveryFields(_info, onCityChanged: () {}),
              const SizedBox(height: 20),
              AizoButton('Save', busy: _busy, onPressed: _save),
            ]),
          ),
        ),
      );
}
