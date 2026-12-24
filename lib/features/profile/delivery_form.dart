import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/widgets.dart';

const cities = ['Cairo', 'Giza', 'Alexandria', 'Qalyubia', 'Dakahlia', 'Sharqia', 'Other governorate'];

/// The delivery details, shared by the profile and the checkout screens.
class DeliveryInfo {
  final name = TextEditingController();
  final phone = TextEditingController();
  final address = TextEditingController();
  String city = cities.first;

  void fill(Map<String, dynamic> user) {
    name.text = user['name'] ?? '';
    phone.text = user['phone'] ?? '';
    address.text = user['address'] ?? '';
    if (cities.contains(user['city'])) city = user['city'];
  }

  Map<String, dynamic> toMap() => {
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'city': city,
        'address': address.text.trim(),
      };

  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
  }
}

class DeliveryFields extends StatelessWidget {
  const DeliveryFields(this.info, {super.key, required this.onCityChanged});
  final DeliveryInfo info;
  final VoidCallback onCityChanged;

  @override
  Widget build(BuildContext context) => Column(children: [
        TextFormField(
          controller: info.name,
          decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => validateRequired(v, 'Enter your name'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: info.phone,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
          decoration: const InputDecoration(labelText: 'Mobile number', prefixIcon: Icon(Icons.phone_outlined)),
          validator: (v) => RegExp(r'^01[0125]\d{8}$').hasMatch(v ?? '') ? null : 'Enter an 11-digit mobile number',
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: info.city,
          decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city)),
          items: [for (final c in cities) DropdownMenuItem(value: c, child: Text(c))],
          onChanged: (v) {
            info.city = v ?? info.city;
            onCityChanged();
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: info.address,
          maxLines: 2,
          decoration: const InputDecoration(
              labelText: 'Street, building, floor, apartment', prefixIcon: Icon(Icons.home_outlined)),
          validator: (v) => (v?.trim().length ?? 0) < 8 ? 'Enter your full address' : null,
        ),
      ]);
}
