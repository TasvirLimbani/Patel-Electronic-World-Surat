import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/platform/file_share.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/contact_launcher.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/invoice_pdf.dart';
import '../../../data/models/job.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/contact_buttons.dart';
import '../../settings/providers/settings_providers.dart';

/// "Invoice" button: builds an A4 PDF of every pending job of the customer
/// with this phone number and shares it on WhatsApp. Used on the job and
/// customer detail screens.
///
/// Phones: the PDF goes to the share sheet → WhatsApp → the customer's chat.
/// Desktop browsers can't share files, so the PDF is downloaded and the
/// customer's WhatsApp chat is opened to attach it.
class InvoiceButton extends ConsumerStatefulWidget {
  const InvoiceButton({super.key, required this.customerName, required this.phone});

  final String customerName;
  final String phone;

  @override
  ConsumerState<InvoiceButton> createState() => _InvoiceButtonState();
}

class _InvoiceButtonState extends ConsumerState<InvoiceButton> {
  bool _busy = false;

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final jobs = await ref.read(jobRepositoryProvider).pendingForPhone(widget.phone);
      if (!mounted) return;
      if (jobs.isEmpty) {
        showAppSnack(context, 'No pending entries for this customer', error: true);
        return;
      }

      InvoiceBusiness business = const InvoiceBusiness(name: AppConstants.appName);
      try {
        final s = await ref.read(settingsProvider.future);
        business = InvoiceBusiness(
          name: s.businessName.trim().isEmpty ? AppConstants.appName : s.businessName.trim(),
          address: s.address,
          phone: s.phone,
          email: s.email,
        );
      } catch (_) {
        // Settings are optional on the invoice.
      }

      final bytes = await InvoicePdf.build(
        business: business,
        customerName: widget.customerName,
        customerPhone: widget.phone,
        jobs: jobs,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      // A fresh tap is needed: browsers block sharing after a long wait.
      await _showReady(bytes, jobs, business.name);
    } catch (e) {
      if (mounted) showAppSnack(context, ApiException.describe(e), error: true);
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Future<void> _showReady(Uint8List bytes, List<Job> jobs, String businessName) async {
    final total = jobs.fold<double>(0, (s, j) => s + j.amount);
    final name = Fmt.titleCase(widget.customerName.trim());
    final safeName = widget.customerName.trim().replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    final fileName =
        'Invoice_${safeName.isEmpty ? 'customer' : safeName}_${DateFormat('dd-MM-yyyy').format(DateTime.now())}.pdf';
    final message = 'Hello${name.isEmpty ? '' : ' $name'},\n'
        'Your pending invoice from $businessName: ${jobs.length} '
        '${jobs.length == 1 ? 'job' : 'jobs'}, total ${Fmt.money(total)}.\n'
        'Thank you!';

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) {
        final t = Theme.of(sheet).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFFE53935), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Invoice ready', style: t.titleMedium),
                          const SizedBox(height: 2),
                          Text(fileName, style: t.bodySmall, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${jobs.length} pending ${jobs.length == 1 ? 'entry' : 'entries'} · Total ${Fmt.money(total)}',
                  style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF128C7E)),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share on WhatsApp'),
                  onPressed: () async {
                    final result = await shareOrDownloadFile(
                      bytes: bytes,
                      fileName: fileName,
                      mimeType: 'application/pdf',
                      title: 'Invoice',
                      text: message,
                    );
                    if (!sheet.mounted) return;
                    Navigator.of(sheet).pop();
                    if (!mounted) return;
                    switch (result) {
                      case FileShareResult.shared:
                      case FileShareResult.cancelled:
                        break;
                      case FileShareResult.downloaded:
                        showAppSnack(context, 'PDF downloaded — attach it in the WhatsApp chat');
                        await ContactLauncher.whatsApp(context, widget.phone, text: message);
                      case FileShareResult.unsupported:
                        showAppSnack(context, 'Sharing is not supported on this device', error: true);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final noPhone = widget.phone.trim().isEmpty;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: noPhone || _busy ? null : _create,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF128C7E),
          side: BorderSide(color: whatsAppGreen.withValues(alpha: 0.5)),
          backgroundColor: whatsAppGreen.withValues(alpha: 0.06),
        ),
        icon: _busy
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.receipt_long_rounded, size: 18),
        label: Text(_busy ? 'Preparing invoice…' : 'Invoice'),
      ),
    );
  }
}
