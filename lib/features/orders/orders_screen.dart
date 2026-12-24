import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/store.dart';

const orderStatuses = ['Placed', 'Shipped', 'Delivered'];

String orderNumber(String id) => '#${id.substring(0, id.length < 6 ? id.length : 6).toUpperCase()}';

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen(this.orderId, {super.key});
  final String orderId;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: EmptyState(
            icon: Icons.check_circle_outline,
            title: 'Order ${orderNumber(orderId)} placed!',
            text: 'You can follow it in Profile, then My orders.',
            action: FilledButton(
              onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Continue shopping'),
            ),
          ),
        ),
      );
}

/// Order history. With admin = true it shows everyone's orders and can change their status.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.admin = false});
  final bool admin;
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final Stream<List<Map<String, dynamic>>> _orders = widget.admin ? allOrdersStream() : myOrdersStream();

  String _date(Timestamp? time) {
    final d = time?.toDate() ?? DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.admin ? 'Customer orders' : 'My orders')),
        body: AsyncView<List<Map<String, dynamic>>>(
          stream: _orders,
          builder: (context, orders) {
            if (orders.isEmpty) return const EmptyState(icon: Icons.receipt_long, title: 'No orders yet');
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _order(orders[i]),
            );
          },
        ),
      );

  Widget _order(Map<String, dynamic> o) {
    final items = List<Map<String, dynamic>>.from(o['items'] ?? const []);
    final card = o['paymentMethod'] == 'Card' ? ' ending ${o['cardLast4']}' : '';
    return Card(
      key: ValueKey(o['id']),
      child: ExpansionTile(
        shape: const Border(),
        title: Text('${orderNumber(o['id'])}  ·  ${egp(o['total'] ?? 0)}',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${_date(o['createdAt'] as Timestamp?)}  ·  ${o['status']}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ProductImage(item['image'] ?? '', width: 52, height: 52),
              title: Text(item['name'] ?? ''),
              subtitle: Text('${item['quantity']} x ${egp(item['price'] ?? 0)}'
                  '${(item['size'] ?? '') == '' ? '' : '  ·  Size ${item['size']}'}'),
            ),
          const Divider(),
          Text('Delivery: ${egp(o['deliveryFee'] ?? 0)}'),
          Text('Payment: ${o['paymentMethod']}$card'),
          Text('${o['name']}  ·  ${o['phone']}'),
          Text('${o['address']}, ${o['city']}', style: const TextStyle(color: C.grey)),
          if (widget.admin) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final s in orderStatuses)
                ChoiceChip(
                  label: Text(s),
                  selected: o['status'] == s,
                  onSelected: (_) => runSafely(context, () => setOrderStatus(o['id'], s)),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}
