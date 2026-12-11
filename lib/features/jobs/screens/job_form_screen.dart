import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/providers/refresh.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/customer.dart';
import '../../../data/models/job.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../../../shared/widgets/suggestion_field.dart';
import '../providers/jobs_providers.dart';
import '../widgets/job_image_picker.dart';

/// Screens 6 (Add Job) and 7 (Edit Job).
class JobFormScreen extends ConsumerWidget {
  const JobFormScreen({super.key, this.jobId});

  final int? jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (jobId == null) return const _JobForm(original: null);
    final async = ref.watch(jobDetailProvider(jobId!));
    return async.when(
      data: (job) => _JobForm(original: job),
      loading: () => const SubPageScaffold(
        title: 'Edit Job',
        navIndex: 1,
        fallbackPath: '/jobs',
        body: SkeletonList(count: 5),
      ),
      error: (e, _) => SubPageScaffold(
        title: 'Edit Job',
        navIndex: 1,
        fallbackPath: '/jobs',
        body: ErrorState(error: e, onRetry: () => ref.invalidate(jobDetailProvider(jobId!))),
      ),
    );
  }
}

enum _NumberCheck { idle, checking, available, taken, failed }

class _JobForm extends ConsumerStatefulWidget {
  const _JobForm({required this.original});

  final Job? original;

  @override
  ConsumerState<_JobForm> createState() => _JobFormState();
}

class _JobFormState extends ConsumerState<_JobForm> {
  final _form = GlobalKey<FormState>();
  late final Job? o = widget.original;
  late final _carName = TextEditingController(text: o?.carName ?? '');
  late final _ownerName = TextEditingController(text: o?.ownerName ?? '');
  late final _phone = TextEditingController(
    text: o == null ? '' : Validators.localDigits(o!.ownerPhone),
  );
  late final _category = TextEditingController(text: o?.category ?? '');
  late final _jobNumber = TextEditingController(text: o?.jobNumber ?? '');
  late final _amount = TextEditingController(
    text: o == null ? '' : Fmt.apiAmount(o!.amount),
  );
  late JobStatus _status = o?.status ?? JobStatus.pending;

  final _jobNumberFocus = FocusNode();
  _NumberCheck _check = _NumberCheck.idle;
  String _checkedNumber = '';
  bool _saving = false;

  PickedImage? _picked;
  bool _removeExisting = false;
  String? _uploadedKey; // reused if saving is retried after an upload
  double? _uploadProgress;

  bool get _isEdit => o != null;

  @override
  void initState() {
    super.initState();
    _jobNumberFocus.addListener(() {
      if (!_jobNumberFocus.hasFocus) _checkJobNumber();
    });
  }

  @override
  void dispose() {
    for (final c in [_carName, _ownerName, _phone, _category, _jobNumber, _amount]) {
      c.dispose();
    }
    _jobNumberFocus.dispose();
    super.dispose();
  }

  bool _needsCheck(String number) =>
      number.isNotEmpty && !(_isEdit && number == o!.jobNumber.trim());

  /// Asks `check_jobnumber.php`. Returns false only when the number is taken.
  Future<bool> _checkJobNumber() async {
    final number = _jobNumber.text.trim();
    if (!_needsCheck(number)) {
      setState(() => _check = _NumberCheck.idle);
      return true;
    }
    if (number == _checkedNumber && _check == _NumberCheck.available) return true;
    if (number == _checkedNumber && _check == _NumberCheck.taken) return false;
    setState(() => _check = _NumberCheck.checking);
    try {
      final free = await ref.read(jobRepositoryProvider).isJobNumberAvailable(number);
      if (!mounted || _jobNumber.text.trim() != number) return free;
      setState(() {
        _checkedNumber = number;
        _check = free ? _NumberCheck.available : _NumberCheck.taken;
      });
      _form.currentState?.validate();
      return free;
    } catch (_) {
      if (mounted) setState(() => _check = _NumberCheck.failed);
      return true; // The server still rejects duplicates on save.
    }
  }

  /// What to store in the job's `image` field: a freshly uploaded key, empty
  /// when removed, or the current value.
  Future<String> _resolveImage() async {
    final picked = _picked;
    if (picked != null) {
      setState(() => _uploadProgress = 0);
      try {
        _uploadedKey ??= await ref.read(mediaUploadServiceProvider).uploadImage(
              bytes: picked.bytes,
              fileName: picked.fileName,
              contentType: picked.contentType,
              onProgress: (p) {
                if (mounted) setState(() => _uploadProgress = p);
              },
            );
      } finally {
        if (mounted) setState(() => _uploadProgress = null);
      }
      return _uploadedKey!;
    }
    if (_removeExisting) return '';
    return o?.image ?? '';
  }

  JobInput _input(String image) {
    final digits = Validators.localDigits(_phone.text);
    final phone = _isEdit && Validators.localDigits(o!.ownerPhone) == digits
        ? o!.ownerPhone
        : Validators.toApiPhone(digits);
    return JobInput(
      amount: Fmt.apiAmount(double.parse(_amount.text.trim())),
      carName: _carName.text.trim(),
      status: _status,
      category: _category.text.trim(),
      image: image,
      jobNumber: _jobNumber.text.trim(),
      ownerName: _ownerName.text.trim(),
      ownerPhone: phone,
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final free = await _checkJobNumber();
      if (!free) {
        _form.currentState!.validate();
        return;
      }
      final image = await _resolveImage();
      final repo = ref.read(jobRepositoryProvider);
      if (_isEdit) {
        final changed = await repo.update(o!, _input(image));
        if (!mounted) return;
        if (!changed) {
          showAppSnack(context, 'No changes to save');
          return;
        }
        refreshBusinessData(ref);
        showAppSnack(context, 'Job updated');
      } else {
        await repo.add(_input(image));
        if (!mounted) return;
        refreshBusinessData(ref);
        showAppSnack(context, 'Job added');
      }
      context.canPop() ? context.pop() : context.go('/jobs');
    } catch (e) {
      if (mounted) showAppSnack(context, ApiException.describe(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget? _jobNumberSuffix() {
    switch (_check) {
      case _NumberCheck.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
        );
      case _NumberCheck.available:
        return const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20);
      case _NumberCheck.taken:
        return const Icon(Icons.error_rounded, color: AppColors.reject, size: 20);
      case _NumberCheck.failed:
        return const Tooltip(
          message: 'Could not check availability',
          child: Icon(Icons.help_outline_rounded, color: AppColors.pending, size: 20),
        );
      case _NumberCheck.idle:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggestAsync = ref.watch(jobFormSuggestionsProvider);
    final sg = suggestAsync.value ?? JobFormSuggestions.empty;
    final loadingSuggestions = suggestAsync.isLoading && !suggestAsync.hasValue;
    const gap = SizedBox(height: 14);

    void fillCustomer(SuggestionOption opt) {
      final c = opt.data;
      if (c is! Customer) return;
      setState(() {
        _ownerName.text = c.name;
        _phone.text = Validators.localDigits(c.phone);
      });
    }

    final customerByName = [
      for (final c in sg.customers)
        SuggestionOption(
          fill: c.name,
          title: Fmt.titleCase(c.name),
          subtitle: Fmt.phone(c.phone),
          icon: Icons.person_outline_rounded,
          data: c,
        ),
    ];
    final customerByPhone = [
      for (final c in sg.customers)
        SuggestionOption(
          fill: Validators.localDigits(c.phone),
          title: Fmt.phone(c.phone),
          subtitle: Fmt.titleCase(c.name),
          icon: Icons.phone_outlined,
          data: c,
        ),
    ];

    final fields = <Widget>[
      SuggestionTextField(
        label: 'Car Name',
        required: true,
        controller: _carName,
        hint: 'Enter car name',
        loading: loadingSuggestions,
        textCapitalization: TextCapitalization.words,
        validator: (v) => Validators.required(v, 'Car name'),
        options: [
          for (final c in sg.carNames)
            SuggestionOption(fill: c, title: Fmt.titleCase(c), icon: Icons.directions_car_outlined),
        ],
      ),
      SuggestionTextField(
        label: 'Owner Name',
        required: true,
        controller: _ownerName,
        hint: 'Enter owner name',
        loading: loadingSuggestions,
        textCapitalization: TextCapitalization.words,
        validator: (v) => Validators.required(v, 'Owner name'),
        options: customerByName,
        onSelected: fillCustomer,
      ),
      SuggestionTextField(
        label: 'Owner Phone',
        required: true,
        controller: _phone,
        hint: 'Enter phone number',
        loading: loadingSuggestions,
        keyboardType: TextInputType.phone,
        inputFormatters: phoneFormatters,
        prefix: const PhonePrefix(),
        validator: Validators.phone,
        options: customerByPhone,
        onSelected: fillCustomer,
      ),
      SuggestionTextField(
        label: 'Category',
        controller: _category,
        hint: 'e.g. ECM',
        loading: loadingSuggestions,
        textCapitalization: TextCapitalization.characters,
        options: [
          for (final c in sg.categories)
            SuggestionOption(fill: c, title: c, icon: Icons.category_outlined),
        ],
      ),
      AppTextField(
        label: 'Job Number',
        required: true,
        controller: _jobNumber,
        focusNode: _jobNumberFocus,
        hint: 'Enter job number',
        textCapitalization: TextCapitalization.characters,
        suffix: _jobNumberSuffix(),
        onChanged: (_) {
          if (_check != _NumberCheck.idle) setState(() => _check = _NumberCheck.idle);
        },
        validator: (v) {
          // Older records were saved without a job number; don't block editing them.
          final mustHave = !_isEdit || o!.jobNumber.trim().isNotEmpty;
          final r = mustHave ? Validators.required(v, 'Job number') : null;
          if (r != null) return r;
          if (_check == _NumberCheck.taken && v!.trim() == _checkedNumber) {
            return 'This job number already exists';
          }
          return null;
        },
      ),
      SuggestionTextField(
        label: 'Amount (₹)',
        required: true,
        controller: _amount,
        hint: 'Enter amount',
        loading: loadingSuggestions,
        options: [
          for (final a in sg.amounts)
            SuggestionOption(
              fill: a == a.truncateToDouble() ? a.toInt().toString() : a.toStringAsFixed(2),
              title: Fmt.money(a),
              icon: Icons.currency_rupee_rounded,
            ),
        ],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [amountFormatter],
        validator: Validators.amount,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Status', required: true),
          _StatusSelector(value: _status, onChanged: (s) => setState(() => _status = s)),
        ],
      ),
      JobImagePicker(
        enabled: !_saving,
        picked: _picked,
        existingUrl: _removeExisting ? null : o?.displayImageUrl,
        existingFallbackUrl: o?.rawImageUrl,
        onPicked: (img) => setState(() {
          _picked = img;
          _uploadedKey = null;
        }),
        onRemove: () => setState(() {
          _picked = null;
          _uploadedKey = null;
          _removeExisting = true;
        }),
      ),
    ];

    return SubPageScaffold(
      title: _isEdit ? 'Edit Job' : 'Add Job',
      navIndex: 1,
      fallbackPath: '/jobs',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_uploadProgress != null) ...[
            Row(
              children: [
                const Icon(Icons.cloud_upload_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(
                  'Uploading photo… ${(_uploadProgress! * 100).round()}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: _uploadProgress! > 0 ? _uploadProgress : null,
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 10),
          ],
          PrimaryButton(
            label: _isEdit ? 'Update Job' : 'Save Job',
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < fields.length; i++) ...[
                    if (i > 0) gap,
                    fields[i],
                  ],
                ],
              ),
            ).entrance(),
            if (!_isEdit)
              Padding(
                padding: const EdgeInsets.only(top: 12, left: 4, right: 4),
                child: Text(
                  'The customer is created or updated automatically from the owner phone number.',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pending / Cash / Reject radio row.
class _StatusSelector extends StatelessWidget {
  const _StatusSelector({required this.value, required this.onChanged});

  final JobStatus value;
  final ValueChanged<JobStatus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final s in JobStatus.values)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: s == JobStatus.values.last ? 0 : 8),
              child: Semantics(
                selected: value == s,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChanged(s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                    decoration: BoxDecoration(
                      color: value == s ? s.color.withValues(alpha: 0.1) : AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: value == s ? s.color : AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: value == s ? s.color : AppColors.textSecondary,
                              width: value == s ? 5 : 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            s.label,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: value == s ? FontWeight.w600 : FontWeight.w500,
                              color: value == s ? s.color : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
