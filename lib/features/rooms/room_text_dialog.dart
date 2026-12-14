import 'package:flutter/material.dart';

/// Returns the trimmed text, or null when cancelled.
class RoomTextDialog extends StatefulWidget {
  const RoomTextDialog({
    super.key,
    required this.title,
    required this.label,
    required this.action,
    required this.validator,
    this.maxLength,
  });

  final String title;
  final String label;
  final String action;
  final FormFieldValidator<String> validator;
  final int? maxLength;

  @override
  State<RoomTextDialog> createState() => _RoomTextDialogState();
}

class _RoomTextDialogState extends State<RoomTextDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: widget.maxLength,
          decoration: InputDecoration(labelText: widget.label),
          validator: widget.validator,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
