import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/providers/refresh.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/customer.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../providers/customers_providers.dart';

/// Screens 10 (Add Customer) and 11 (Edit Customer).
/// Fields are those the API accepts: name, phone, address, notes.
class CustomerFormScreen extends ConsumerWidget {
  const CustomerFormScreen({super.key, this.customerId});

  final int? customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (customerId == null) return const _CustomerForm(original: null);
    final async = ref.watch(customerOverviewProvider(customerId!));
    return async.when(
      data: (d) => _CustomerForm(original: d.customer),
      loading: () => const SubPageScaffold(
        title: 'Edit Customer',
        navIndex: 2,
        fallbackPath: '/customers',
        body: SkeletonList(count: 4),
      ),
      error: (e, _) => SubPageScaffold(
        title: 'Edit Customer',
        navIndex: 2,
        fallbackPath: '/customers',
        body: ErrorState(
          error: e,
          onRetry: () => ref.invalidate(customerOverviewProvider(customerId!)),
        ),
      ),
    );
  }
}

class _CustomerForm extends ConsumerStatefulWidget {
  const _CustomerForm({required this.original});

  final Customer? original;

  @override
  ConsumerState<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends ConsumerState<_CustomerForm> {
  final _form = GlobalKey<FormState>();
  late final Customer? o = widget.original;
  late final _name = TextEditingController(text: o?.name ?? '');
  late final _phone =
      TextEditingController(text: o == null ? '' : Validators.localDigits(o!.phone));
  late final _address = TextEditingController(text: o?.address ?? '');
  late final _notes = TextEditingController(text: o?.notes ?? '');
  bool _saving = false;

  bool get _isEdit => o != null;

  @override
  void dispose() {
    for (final c in [_name, _phone, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    final digits = Validators.localDigits(_phone.text);
    final phone = _isEdit && Validators.localDigits(o!.phone) == digits
        ? o!.phone
        : Validators.toApiPhone(digits);
    final input = CustomerInput(
      name: _name.text.trim(),
      phone: phone,
      address: _address.text.trim(),
      notes: _notes.text.trim(),
    );
    setState(() => _saving = true);
    try {
      final repo = ref.read(customerRepositoryProvider);
      if (_isEdit) {
        await repo.update(o!.id, input);
      } else {
        await repo.add(input);
      }
      if (!mounted) return;
      refreshBusinessData(ref);
      showAppSnack(context, _isEdit ? 'Customer updated' : 'Customer added');
      context.canPop() ? context.pop() : context.go('/customers');
    } catch (e) {
      if (mounted) showAppSnack(context, ApiException.describe(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return SubPageScaffold(
      title: _isEdit ? 'Edit Customer' : 'Add Customer',
      navIndex: 2,
      fallbackPath: '/customers',
      bottom: PrimaryButton(
        label: _isEdit ? 'Update Customer' : 'Save Customer',
        loading: _saving,
        onPressed: _save,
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
                  AppTextField(
                    label: 'Owner Name',
                    required: true,
                    controller: _name,
                    hint: 'Enter owner name',
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    validator: (v) => Validators.required(v, 'Name'),
                  ),
                  gap,
                  AppTextField(
                    label: 'Phone Number',
                    required: true,
                    controller: _phone,
                    hint: 'Enter phone number',
                    keyboardType: TextInputType.phone,
                    inputFormatters: phoneFormatters,
                    prefix: const PhonePrefix(),
                    validator: Validators.phone,
                  ),
                  gap,
                  AppTextField(
                    label: 'Address (Optional)',
                    controller: _address,
                    hint: 'Enter address',
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                  gap,
                  AppTextField(
                    label: 'Notes (Optional)',
                    controller: _notes,
                    hint: 'Anything to remember about this customer',
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ],
              ),
            ).entrance(),
          ],
        ),
      ),
    );
  }
}
