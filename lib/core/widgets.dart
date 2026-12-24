import 'package:flutter/material.dart';
import 'theme.dart';

void showMessage(BuildContext context, String text, {bool error = false}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        backgroundColor: error ? C.red : C.black,
        behavior: SnackBarBehavior.floating,
      ));

String? validateRequired(String? v, String message) =>
    (v?.trim().isEmpty ?? true) ? message : null;

String? validateEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '') ? null : 'Enter a valid email';

String? validatePassword(String? v) =>
    (v?.length ?? 0) >= 6 ? null : 'At least 6 characters';

/// The AIZO logo made of text, so it needs no image file.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 44});
  final double size;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size, fontWeight: FontWeight.w900, letterSpacing: size / 6, color: C.white);
    return Text.rich(TextSpan(style: style, children: const [
      TextSpan(text: 'AI'),
      TextSpan(text: 'Z', style: TextStyle(color: C.red)),
      TextSpan(text: 'O'),
    ]));
  }
}

class AizoField extends StatefulWidget {
  const AizoField({super.key, required this.hint, required this.icon, required this.validator,
      this.controller, this.isPassword = false, this.keyboardType, this.action = TextInputAction.next});
  final String hint;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final TextEditingController? controller;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction action;
  @override
  State<AizoField> createState() => _AizoFieldState();
}

class _AizoFieldState extends State<AizoField> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          obscureText: widget.isPassword && _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.action,
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: Icon(widget.icon),
            suffixIcon: widget.isPassword
                ? IconButton(
                    icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _hidden = !_hidden))
                : null,
          ),
        ),
      );
}

class AizoButton extends StatelessWidget {
  const AizoButton(this.label, {super.key, required this.onPressed, this.busy = false});
  final String label;
  final VoidCallback onPressed;
  final bool busy;
  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: C.white))
            : Text(label),
      );
}

/// Prices are whole Egyptian pounds.
String egp(num amount) => 'EGP $amount';

/// Runs a Firestore action and shows the result or the error to the user.
Future<void> runSafely(BuildContext context, Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) showMessage(context, success);
  } catch (e) {
    if (context.mounted) showMessage(context, errorText(e), error: true);
  }
}

String errorText(Object e) {
  final text = e.toString();
  if (text.contains('permission-denied')) return 'Permission denied. Check the Firestore rules';
  if (text.contains('unavailable')) return 'Check your internet connection';
  return text;
}

/// A StreamBuilder that also handles "loading" and "error".
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.stream, required this.builder});
  final Stream<T> stream;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(icon: Icons.error_outline, title: 'Something went wrong', text: errorText(snapshot.error!));
          }
          final data = snapshot.data;
          if (data == null) return const Center(child: CircularProgressIndicator(color: C.red));
          return builder(context, data);
        },
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.text = '', this.action});
  final IconData icon;
  final String title, text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: C.grey),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: C.grey)),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

/// Shows an asset image or an internet image.
class ProductImage extends StatelessWidget {
  const ProductImage(this.path, {super.key, this.width, this.height});
  final String path;
  final double? width, height;

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext context, Object error, StackTrace? stack) => Container(
        width: width,
        height: height,
        color: C.light,
        child: const Icon(Icons.image_not_supported_outlined, color: C.grey));
    return path.startsWith('http')
        ? Image.network(path, width: width, height: height, fit: BoxFit.cover, errorBuilder: broken)
        : Image.asset(path, width: width, height: height, fit: BoxFit.cover, errorBuilder: broken);
  }
}
