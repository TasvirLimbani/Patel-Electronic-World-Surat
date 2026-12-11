import '../../core/constants/api_constants.dart';
import '../models/customer.dart';
import '../models/paged.dart';
import '../services/customer_service.dart';

class CustomerRepository {
  CustomerRepository(this._service);

  final CustomerService _service;

  Future<Paged<Customer>> list({required int page, required int limit}) =>
      _service.list(page: page, limit: limit);

  /// Every customer, fetched page by page at the server's maximum page size.
  /// Used for search and filtering because the API cannot search customers.
  Future<List<Customer>> fetchAll() async {
    final first = await _service.list(page: 1, limit: ApiConstants.maxPageSize);
    final all = [...first.items];
    final pages = first.pagination.totalPages;
    if (pages > 1) {
      final rest = await Future.wait([
        for (var p = 2; p <= pages; p++) _service.list(page: p, limit: ApiConstants.maxPageSize),
      ]);
      for (final page in rest) {
        all.addAll(page.items);
      }
    }
    return all;
  }

  Future<CustomerDetails> getOne(int id, {String? month}) => _service.getOne(id, month: month);

  Future<void> add(CustomerInput input) => _service.add(input);

  Future<void> update(int id, CustomerInput input) => _service.edit(id, input);

  Future<void> delete(int id) => _service.delete(id);
}
