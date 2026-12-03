// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:library_api_app/core/utils/validators.dart';
import 'package:library_api_app/core/widgets/app_button.dart';
import 'package:library_api_app/core/widgets/app_text_field.dart';
import 'package:library_api_app/core/widgets/error_banner.dart';

/// Shared form widget used by both create and edit book screens.
class BookForm extends StatefulWidget {
  const BookForm({
    super.key,
    this.initialTitle = '',
    this.initialAuthor = '',
    this.initialYear,
    required this.submitLabel,
    required this.isSubmitting,
    this.errorMessage,
    required this.onSubmit,
    required this.onCancel,
  });

  final String initialTitle;
  final String initialAuthor;
  final int? initialYear;
  final String submitLabel;
  final bool isSubmitting;
  final String? errorMessage;
  final Future<void> Function({
    required String title,
    required String author,
    required int publicationYear,
  })
  onSubmit;
  final VoidCallback onCancel;

  @override
  State<BookForm> createState() => _BookFormState();
}

class _BookFormState extends State<BookForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _yearController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _authorController = TextEditingController(text: widget.initialAuthor);
    _yearController = TextEditingController(
      text: widget.initialYear != null ? widget.initialYear.toString() : '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    await widget.onSubmit(
      title: _titleController.text.trim(),
      author: _authorController.text.trim(),
      publicationYear: int.parse(_yearController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.errorMessage != null && widget.errorMessage!.isNotEmpty)
            ErrorBanner(message: widget.errorMessage!),
          AppTextField(
            controller: _titleController,
            label: 'Book Title',
            hint: 'e.g. Clean Architecture',
            prefixIcon: Icons.title_rounded,
            maxLength: 150,
            textInputAction: TextInputAction.next,
            enabled: !widget.isSubmitting,
            validator: Validators.bookTitle,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _authorController,
            label: 'Author',
            hint: 'e.g. Robert C. Martin',
            prefixIcon: Icons.person_outline_rounded,
            maxLength: 100,
            textInputAction: TextInputAction.next,
            enabled: !widget.isSubmitting,
            validator: Validators.bookAuthor,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _yearController,
            label: 'Publication Year',
            hint: 'e.g. 2017',
            prefixIcon: Icons.calendar_today_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            enabled: !widget.isSubmitting,
            validator: Validators.publicationYear,
            onFieldSubmitted: (_) => _handleSubmit(),
          ),
          const SizedBox(height: 24),
          AppButton(
            label: widget.submitLabel,
            isLoading: widget.isSubmitting,
            onPressed: _handleSubmit,
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Cancel',
            isOutlined: true,
            onPressed: widget.isSubmitting ? null : widget.onCancel,
          ),
        ],
      ),
    );
  }
}
