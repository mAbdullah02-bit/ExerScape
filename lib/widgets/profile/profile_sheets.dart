import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../providers/app_provider.dart';
import '../auth/auth_text_field.dart';
import '../auth/auth_validators.dart';
import '../common/app_bottom_sheet.dart';
import '../common/primary_button.dart';
import '../common/user_avatar.dart';
import 'profile_photo_picker.dart';

/// Edit the profile picture: a photo from the gallery / camera, or
/// initials on a coloured background (also used as the fallback).
Future<void> showAvatarEditorSheet(BuildContext context) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => _AvatarEditor(provider: provider),
  );
}

class _AvatarEditor extends StatefulWidget {
  final AppProvider provider;
  const _AvatarEditor({required this.provider});

  @override
  State<_AvatarEditor> createState() => _AvatarEditorState();
}

class _AvatarEditorState extends State<_AvatarEditor> {
  late final _controller =
      TextEditingController(text: widget.provider.user.avatarInitials);
  late int _style = widget.provider.avatarStyle;
  late Uint8List? _image = widget.provider.avatarImage;
  bool _picking = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool camera}) async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final bytes = await ProfilePhotoPicker.pick(camera: camera);
      if (bytes != null && mounted) setState(() => _image = bytes);
    } on PhotoTooLargeException catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } catch (e) {
      if (mounted) {
        setState(() => _error = camera
            ? 'Could not open the camera. Check the app’s camera permission.'
            : 'Could not open your photos. Check the app’s photo permission.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    final p = widget.provider;
    final original = p.avatarImage;
    if (_image != original) {
      if (_image == null) {
        p.removeAvatarImage();
      } else {
        p.setAvatarImage(_image!);
      }
    }
    p.updateAvatar(initials: _controller.text, style: _style);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetHeader(
          title: 'Edit profile picture',
          subtitle: 'Use a photo, or your initials on a colour.',
        ),
        Center(
          child: ValueListenableBuilder(
            valueListenable: _controller,
            builder: (_, value, __) => UserAvatar(
              initials: value.text.trim().isEmpty
                  ? '?'
                  : value.text.trim().toUpperCase(),
              style: _style,
              image: _image,
              size: 88,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _picking ? null : () => _pick(camera: false),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Gallery'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _picking ? null : () => _pick(camera: true),
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Camera'),
              ),
            ),
          ],
        ),
        if (_image != null)
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _image = null),
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.intensityHigh, size: 18),
              label: const Text('Remove photo',
                  style: TextStyle(color: AppColors.intensityHigh)),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!,
                style: const TextStyle(
                    color: AppColors.intensityHigh, fontSize: 12)),
          ),
        const SizedBox(height: 16),
        Text(
            _image == null
                ? 'Initials'
                : 'Initials (shown if the photo is removed)',
            style: AppTextStyles.fieldLabel),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          maxLength: 2,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'AJ'),
        ),
        const SizedBox(height: 4),
        Row(
          children: List.generate(
            AppColors.avatarGradients.length,
            (index) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                onTap: () => setState(() => _style = index),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient:
                        LinearGradient(colors: AppColors.avatarGradient(index)),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          _style == index ? Colors.white : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        PrimaryButton(label: 'Save', onPressed: _picking ? null : _save),
      ],
    );
  }
}

/// Edit first / last name.
Future<void> showEditNameSheet(BuildContext context) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => _NameEditor(provider: provider),
  );
}

class _NameEditor extends StatefulWidget {
  final AppProvider provider;
  const _NameEditor({required this.provider});

  @override
  State<_NameEditor> createState() => _NameEditorState();
}

class _NameEditorState extends State<_NameEditor> {
  final _form = GlobalKey<FormState>();
  late final _first =
      TextEditingController(text: widget.provider.user.firstName);
  late final _last = TextEditingController(text: widget.provider.user.lastName);

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetHeader(title: 'Edit profile'),
          AuthTextField(
            label: 'First name',
            hint: 'Alex',
            icon: Icons.person_outline_rounded,
            controller: _first,
            validator: AuthValidators.required,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          AuthTextField(
            label: 'Last name',
            hint: 'Johnson',
            icon: Icons.person_outline_rounded,
            controller: _last,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 8),
          Text('Email: ${widget.provider.user.email}',
              style: AppTextStyles.captionFaint),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save',
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              widget.provider
                  .updateName(firstName: _first.text, lastName: _last.text);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
