import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_utils.dart';
import '../models/customer.dart';
import '../models/paged.dart';

/// Endpoints 9–13: customers.
///
/// The list endpoint has no working search parameter (`search` returns HTTP 500
/// and other names are ignored), so searching is done by the repository.
class CustomerService {
  CustomerService(this._api);

  final ApiClient _api;

  Future<Paged<Customer>> list({int page = 1, int limit = ApiConstants.pageSize}) async {
    final data = asMap(await _api.get(ApiConstants.customers, query: {'page': page, 'limit': limit}));
    return Paged(
      items: asMapList(data['items']).map(Customer.fromJson).toList(),
      pagination: Pagination.fromJson(asMap(data['pagination'])),
    );
  }

  /// GET customers/get_one.php?id=&month=YYYY-MM. Without [month] the
  /// `monthly_report` lists every month the customer had jobs.
  Future<CustomerDetails> getOne(int id, {String? month}) async {
    final data = await _api.get(ApiConstants.customerOne, query: {'id': id, 'month': month});
    return CustomerDetails.fromJson(asMap(data));
  }

  Future<dynamic> add(CustomerInput input) => _api.post(ApiConstants.addCustomer, input.toJson());

  Future<dynamic> edit(int id, CustomerInput input) =>
      _api.put(ApiConstants.editCustomer, {'id': id, ...input.toJson()});

  Future<dynamic> delete(int id) => _api.delete(ApiConstants.deleteCustomer, {'id': id});
}
