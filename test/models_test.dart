import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patelelectronicworld/core/utils/json_utils.dart';
import 'package:patelelectronicworld/data/models/app_settings.dart';
import 'package:patelelectronicworld/data/models/customer.dart';
import 'package:patelelectronicworld/data/models/dashboard.dart';
import 'package:patelelectronicworld/data/models/job.dart';
import 'package:patelelectronicworld/data/models/paged.dart';

// Payloads copied from real API responses (trimmed).
const _jobsList = '''
{"items":[{"id":1170,"amount":"1500.00","carname":"ertiga","status":"pending","category":"ECM","image":"","jobnumber":"Q-1542","owner_name":"jash","owner_phone":"7567448668","created_at":"2026-12-10 11:44:57","image_key":"","image_url":null}],
 "status_counts":{"pending":46,"cash":1065,"reject":59},
 "pagination":{"page":1,"limit":3,"total":1170,"total_pages":390}}''';

const _customerDetails = '''
{"customer":{"id":78,"name":"ajay bhai","phone":"+919377020444","address":null,"notes":null,"created_at":"2026-12-11 05:45:41","updated_at":"2026-12-11 05:45:41"},
 "selected_month":null,
 "monthly_report":[{"month":"2024-08","total_jobs":1,"total_amount":"2000.00","pending_amount":"0.00","cash_amount":"2000.00","reject_amount":"0.00","pending_jobs":0,"cash_jobs":1,"reject_jobs":0},
                   {"month":"2024-09","total_jobs":2,"total_amount":"3000.00","pending_amount":"1000.00","cash_amount":"1500.00","reject_amount":"500.00","pending_jobs":1,"cash_jobs":1,"reject_jobs":0}],
 "jobs":[{"id":327,"amount":"2000.00","carname":"i20","status":"cash","category":"","image":"https://example.com/a.jpg","jobnumber":"","owner_name":"ajay bhai","owner_phone":"+919377020444","created_at":"2024-08-12 10:01:52","image_key":"","image_url":"https://preview.example/a"}]}''';

void main() {
  test('parses jobs list with pagination and status counts', () {
    final data = jsonDecode(_jobsList) as Map<String, dynamic>;
    final job = Job.fromJson(asMapList(data['items']).first);
    final pagination = Pagination.fromJson(asMap(data['pagination']));
    final counts = StatusCounts.fromJson(asMap(data['status_counts']));

    expect(job.id, 1170);
    expect(job.amount, 1500.0);
    expect(job.status, JobStatus.pending);
    expect(job.createdAt, DateTime(2026, 12, 10, 11, 44, 57));
    expect(job.imageUrl, isNull);
    expect(job.displayImageUrl, isNull);
    expect(pagination.totalPages, 390);
    expect(pagination.hasMore, isTrue);
    expect(counts.all, 1170);
  });

  test('customer lifetime totals sum the server monthly report', () {
    final d = CustomerDetails.fromJson(jsonDecode(_customerDetails) as Map<String, dynamic>);
    final all = CustomerMonthReport.sum('all', d.monthlyReport);

    expect(d.customer.address, isNull);
    expect(d.jobs.single.displayImageUrl, 'https://preview.example/a');
    expect(all.totalJobs, 3);
    expect(all.totalAmount, 5000);
    expect(all.cashAmount, 3500);
    expect(all.pendingAmount, 1000); // only pending jobs count as pending
  });

  test('daily totals return zero for a day with no jobs', () {
    final d = DailyTotals.fromJson({
      'month': '2026-12',
      'items': [
        {'day': '2026-12-04', 'total_jobs': 5, 'total_amount': '17200.00', 'pending_amount': '14500.00', 'cash_amount': '2700.00'},
      ],
    });
    expect(d.forDay('2026-12-04').cashAmount, 2700);
    expect(d.forDay('2026-12-11').totalJobs, 0);
  });

  test('edit sends only changed fields', () {
    final original = Job.fromJson(asMapList(asMap(jsonDecode(_jobsList))['items']).first);
    const input = JobInput(
      amount: '3500.00',
      carName: 'ertiga',
      status: JobStatus.cash,
      category: 'ECM',
      image: '',
      jobNumber: 'Q-1542',
      ownerName: 'jash',
      ownerPhone: '7567448668',
    );
    expect(input.changesFrom(original), {'amount': '3500.00', 'status': 'cash'});
  });

  test('settings update body has exactly the documented fields', () {
    final s = AppSettings.fromJson({
      'id': 1,
      'business_name': 'Electronic World',
      'logo_key': 'https://i.ibb.co/x/logo.png',
      'theme_color': '#2563EB',
      'address': 'Surat',
      'phone': '+91 95100 48321',
      'email': '',
      'updated_at': '2026-12-11 06:01:08',
      'logo_url': null,
    });
    expect(s.displayLogoUrl, 'https://i.ibb.co/x/logo.png');
    expect(s.toUpdateJson().keys.toSet(),
        {'business_name', 'logo_key', 'theme_color', 'address', 'phone', 'email'});
  });
}
