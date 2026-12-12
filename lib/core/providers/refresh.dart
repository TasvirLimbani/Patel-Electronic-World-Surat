import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/customers/providers/customers_providers.dart';
import '../../features/dashboard/providers/dashboard_providers.dart';
import '../../features/jobs/providers/jobs_providers.dart';

/// Reloads every screen's business data after an add/edit/delete, so totals
/// on the dashboard, lists and details all agree with the server.
void refreshBusinessData(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(dashboardTotalProvider);
  ref.invalidate(recentJobsProvider);
  ref.invalidate(pendingJobsProvider);
  ref.invalidate(jobDetailProvider);
  ref.invalidate(customerOverviewProvider);
  ref.invalidate(customerMonthProvider);
  ref.invalidate(jobFormSuggestionsProvider);
  ref.read(jobsListProvider.notifier).refresh();
  ref.read(customersListProvider.notifier).refresh();
}
