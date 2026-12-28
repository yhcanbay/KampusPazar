import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/department.dart';
import '../../models/profile.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../services/photo_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_select.dart';
import '../../widgets/class_year.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_link.dart';
import '../../widgets/text_validation.dart';
import '../../widgets/user_avatar.dart';

/// SCR-019: profili düzenle.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const double _gap = 14;

  /// Formu dolduran, kayıtlı profil.
  late final Profile _saved = widget.state.profile!;

  late final _fullName = TextEditingController(text: _saved.fullName);
  late final _bio = TextEditingController(text: _saved.bio);
  late String _departmentId = _saved.department.id;
  late int _classYear = _saved.classYear;

  /// Seçilmiş, henüz kaydedilmemiş fotoğraf.
  PickedPhoto? _picked;
  Future<Uint8List?>? _pickedBytes;

  /// Kayıtlı fotoğraf bu formda kaldırıldı mı?
  bool _removed = false;

  /// Bu formda yüklenmeye başlanmış dosyalar.
  final _uploaded = <String>{};

  /// Sonucu bilinmeyen bir kayıtla gönderilmiş dosyalar; sunucudaki profil
  /// bunları gösteriyor olabilir.
  final _mayBeInUse = <String>{};

  /// Üniversitenin bölümleri; okunana kadar `null`.
  List<Department>? _departments;
  AppException? _loadError;

  String? _photoError;
  String? _fullNameError;
  bool _picking = false;
  bool _busy = false;

  /// Kaydedilince profilde duracak fotoğrafın yolu.
  String? get _photoPath =>
      _picked?.path ?? (_removed ? null : _saved.avatarUrl);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _fullName.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final departments = await widget.services.auth.fetchDepartments(
        _saved.university.id,
      );
      if (mounted) setState(() => _departments = departments);
    } on AppException catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _retry() {
    setState(() => _loadError = null);
    unawaited(_load());
  }

  Future<void> _pickPhoto() async {
    if (_picking) return;
    _picking = true;
    try {
      final photo = await widget.services.photos.pick();
      if (!mounted || photo == null) return;
      setState(() {
        _picked = photo;
        _pickedBytes = Future.value(photo.bytes);
        _photoError = null;
      });
    } on AppException catch (error) {
      if (!mounted) return;
      if (error.code == AppErrorCode.invalidInput) {
        setState(
          () => _photoError =
              "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli.",
        );
      } else {
        showError(context, error);
      }
    } finally {
      _picking = false;
    }
  }

  void _removePhoto() => setState(() {
    _picked = null;
    _pickedBytes = null;
    _removed = true;
    _photoError = null;
  });

  Future<void> _submit() async {
    final nameLength = codePointLength(_fullName.text);
    final valid = nameLength >= 2 && nameLength <= 60;
    setState(() {
      _fullNameError = valid ? null : 'Ad soyad 2–60 karakter olmalı.';
      _busy = valid;
    });
    if (!valid) return;

    try {
      widget.state.setProfile(await _save());
      if (!mounted) return;
      showMessage(context, 'Profilin güncellendi.');
      // Kaydederken geri dönüldüyse altındaki ekran kapanmasın.
      if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showError(context, error);
    }
  }

  /// Önce yeni fotoğrafı yükler, sonra profili günceller, en son kullanılmayan
  /// dosyaları siler. Profil böylece hiçbir an olmayan bir dosyayı göstermez.
  Future<Profile> _save() async {
    final photos = widget.services.photos;
    final picked = _picked;
    final path = _photoPath;
    if (picked != null) {
      _uploaded.add(picked.path);
      await photos.upload(picked);
    }

    final Profile profile;
    try {
      profile = await widget.services.profiles.updateProfile(
        fullName: _fullName.text,
        departmentId: _departmentId,
        classYear: _classYear,
        bio: _bio.text,
        avatarUrl: path,
      );
    } on AppException catch (error) {
      if (picked != null) {
        final uncertain =
            error.code == AppErrorCode.network ||
            error.code == AppErrorCode.unexpected;
        if (uncertain) {
          _mayBeInUse.add(picked.path);
        } else if (!_mayBeInUse.contains(picked.path)) {
          unawaited(photos.remove([picked.path]));
        }
      }
      rethrow;
    }

    unawaited(
      photos.remove({?_saved.avatarUrl, ..._uploaded}.difference({path})),
    );
    return profile;
  }

  @override
  Widget build(BuildContext context) {
    const title = 'Profili düzenle';
    final loadError = _loadError;
    if (loadError != null) {
      return PageScaffold.list(
        title: title,
        body: ErrorView(error: loadError, onRetry: _retry),
      );
    }
    final departments = _departments;
    if (departments == null) {
      return const PageScaffold.list(title: title, body: LoadingView());
    }

    return PageScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          _photoSection(),
          AppInput(
            label: 'Ad soyad',
            controller: _fullName,
            error: _fullNameError,
            enabled: !_busy,
            keyboardType: TextInputType.name,
          ),
          AppSelect<String>(
            label: 'Bölüm',
            options: [
              for (final department in departments)
                SelectOption(value: department.id, label: department.name),
            ],
            value: _departmentId,
            onChanged: (id) => setState(() => _departmentId = id),
            enabled: !_busy,
          ),
          AppSelect<int>(
            label: 'Sınıf',
            options: classYearOptions,
            value: _classYear,
            onChanged: (year) => setState(() => _classYear = year),
            enabled: !_busy,
          ),
          AppInput(
            label: 'Hakkında',
            controller: _bio,
            maxLength: 300,
            maxLines: 4,
            enabled: !_busy,
          ),
          _AccountInfo(
            email: widget.services.auth.email,
            universityName: _saved.university.name,
          ),
          PrimaryButton(label: 'Kaydet', loading: _busy, onPressed: _submit),
        ],
      ),
    );
  }

  Widget _photoSection() {
    // Bağlantı, yazı satırının üstünde ve altında dokunma alanı bırakır.
    const linkPadding = EdgeInsets.symmetric(vertical: _gap);
    final photoError = _photoError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        Row(
          spacing: AppSpace.md,
          children: [
            if (_picked == null)
              UserAvatar(
                photos: widget.services.photos,
                name: _saved.fullName,
                path: _photoPath,
                size: AppAvatar.large,
              )
            else
              AppAvatar(
                name: _saved.fullName,
                photo: _pickedBytes,
                size: AppAvatar.large,
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextLink(
                    icon: Icons.photo_camera_outlined,
                    link: 'Fotoğraf seç',
                    padding: linkPadding,
                    onTap: _busy ? null : _pickPhoto,
                  ),
                  if (_photoPath != null)
                    TextLink(
                      link: 'Fotoğrafı kaldır',
                      padding: linkPadding,
                      onTap: _busy ? null : _removePhoto,
                    ),
                  Text(
                    'JPG ya da PNG, en çok 2 MB',
                    style: AppText.note.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (photoError != null) ErrorText(photoError),
      ],
    );
  }
}

/// Değiştirilemeyen hesap bilgileri.
class _AccountInfo extends StatelessWidget {
  const _AccountInfo({required this.email, required this.universityName});

  final String email;
  final String universityName;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in [
              email,
              universityName,
              'E-posta ve üniversite değiştirilemez.',
            ])
              Text(
                line,
                style: AppText.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
