import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../models/product.dart';
import '../../services/store.dart';
import '../orders/orders_screen.dart';
import '../profile/delivery_form.dart';

/// Delivery details + payment (cash, or a DEMO card that charges nothing).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _delivery = DeliveryInfo();
  final _cardName = TextEditingController();
  final _cardNumber = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();

  List<CartItem> _items = [];
  Map<String, Product> _products = {};
  String _payment = 'Cash on delivery';
  bool _loading = true;
  bool _busy = false;

  bool get _byCard => _payment == 'Card';
  int get _subtotal =>
      _items.fold(0, (total, i) => total + (_products[i.productId]?.price ?? 0) * i.quantity);

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Reads the cart, the products and the saved address once.
  Future<void> _load() async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> user = await userDoc.get();
      final items = await cartStream().first;
      final products = await productsStream().first;
      _delivery.fill(user.data() ?? {});
      _items = items;
      _products = {for (final p in products) p.id: p};
    } catch (e) {
      if (mounted) showMessage(context, errorText(e), error: true);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _delivery.dispose();
    _cardName.dispose();
    _cardNumber.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  String get _digits => _cardNumber.text.replaceAll(' ', '');

  String? _checkExpiry(String? v) {
    final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v ?? '');
    if (match == null) return 'Use MM/YY';
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    if (month < 1 || month > 12) return 'Wrong month';
    // Day 0 of the next month is the last day of this month.
    return DateTime(year, month + 1, 0, 23, 59).isBefore(DateTime.now()) ? 'Card expired' : null;
  }

  void _useDemoCard() => setState(() {
        _cardName.text = 'Demo Customer';
        _cardNumber.text = '4242 4242 4242 4242';
        _expiry.text = '12/30';
        _cvv.text = '123';
      });

  Future<void> _confirm() async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'Check the fields marked in red', error: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      var last4 = '';
      if (_byCard) {
        // Simulation only: nothing is sent to a bank.
        await Future.delayed(const Duration(seconds: 2));
        if (_digits == '4000000000000002') throw StoreException('Payment declined (demo). Try another card');
        last4 = _digits.substring(_digits.length - 4); // only these 4 are saved
      }
      final info = _delivery.toMap();
      final orderId = await placeOrder(
        items: _items,
        expectedSubtotal: _subtotal,
        name: info['name'],
        phone: info['phone'],
        city: info['city'],
        address: info['address'],
        paymentMethod: _payment,
        cardLast4: last4,
      );
      // Remember the address for next time. The order is already placed, so don't wait.
      userDoc.update(info).ignore();
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderId)));
    } catch (e) {
      if (mounted) {
        showMessage(context, errorText(e), error: true);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    final fee = deliveryFeeFor(_delivery.city, _subtotal);
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: C.red))
          : _items.isEmpty
              ? const EmptyState(icon: Icons.shopping_cart_outlined, title: 'Your cart is empty')
              : Form(
                  key: _form,
                  // A Column inside a scroll view keeps every field built, so all of them get validated.
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Delivery details', style: titles.titleMedium),
                      const SizedBox(height: 10),
                      DeliveryFields(_delivery, onCityChanged: () => setState(() {})),
                      const SizedBox(height: 20),
                      Text('Payment', style: titles.titleMedium),
                      _paymentOption('Cash on delivery', Icons.payments_outlined),
                      _paymentOption('Card', Icons.credit_card),
                      if (_byCard) ..._cardFields(),
                      const SizedBox(height: 20),
                      Text('Order summary', style: titles.titleMedium),
                      const SizedBox(height: 6),
                      for (final i in _items)
                        _row(
                            '${i.quantity} x ${_products[i.productId]?.name ?? 'Removed item'}'
                            '${i.size.isEmpty ? '' : ' (${i.size})'}',
                            egp((_products[i.productId]?.price ?? 0) * i.quantity)),
                      const Divider(),
                      _row('Subtotal', egp(_subtotal)),
                      _row('Delivery', fee == 0 ? 'Free' : egp(fee)),
                      _row('Total', egp(_subtotal + fee), bold: true),
                      const SizedBox(height: 16),
                      AizoButton(_byCard ? 'Pay ${egp(_subtotal + fee)}' : 'Place order',
                          busy: _busy, onPressed: _confirm),
                    ]),
                  ),
                ),
    );
  }

  Widget _paymentOption(String value, IconData icon) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Card(
          child: ListTile(
            leading: Icon(icon),
            title: Text(value),
            trailing: Icon(_payment == value ? Icons.radio_button_checked : Icons.radio_button_off, color: C.red),
            onTap: () => setState(() => _payment = value),
          ),
        ),
      );

  List<Widget> _cardFields() => [
        const SizedBox(height: 10),
        const Text('Demo payment. Do NOT type a real card.',
            style: TextStyle(color: C.orange, fontWeight: FontWeight.w700)),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(onPressed: _useDemoCard, child: const Text('Fill in the demo card')),
        ),
        TextFormField(
          controller: _cardName,
          decoration: const InputDecoration(labelText: 'Name on card'),
          validator: (v) => validateRequired(v, 'Enter the name on the card'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _cardNumber,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[\d ]')),
            LengthLimitingTextInputFormatter(19),
          ],
          decoration: const InputDecoration(labelText: 'Card number (Visa or Mastercard)'),
          validator: (_) => RegExp(r'^[245]\d{15}$').hasMatch(_digits) ? null : 'Enter 16 digits (starts with 4, 5 or 2)',
        ),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextFormField(
              controller: _expiry,
              keyboardType: TextInputType.datetime,
              inputFormatters: [LengthLimitingTextInputFormatter(5)],
              decoration: const InputDecoration(labelText: 'MM/YY'),
              validator: _checkExpiry,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _cvv,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
              decoration: const InputDecoration(labelText: 'CVV'),
              validator: (v) => v?.length == 3 ? null : '3 digits',
            ),
          ),
        ]),
      ];

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.normal, fontSize: bold ? 18 : 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ]),
    );
  }
}
