import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../domain/entities/purchase_entities.dart';

abstract class PurchaseRepository {
  Future<PurchaseResponse> executePurchase(PurchaseRequest request);
  Future<TransactionTicket> getTicket(int folio);
}

class ExecutePurchaseUseCase {
  const ExecutePurchaseUseCase(this._repository);
  final PurchaseRepository _repository;

  Future<PurchaseResponse> call(PurchaseRequest request) =>
      _repository.executePurchase(request);
}

class GetTicketUseCase {
  const GetTicketUseCase(this._repository);
  final PurchaseRepository _repository;

  Future<TransactionTicket> call(int folio) => _repository.getTicket(folio);
}

class PurchaseRepositoryImpl implements PurchaseRepository {
  const PurchaseRepositoryImpl(this._client);

  final DioClient _client;

  @override
  Future<PurchaseResponse> executePurchase(PurchaseRequest request) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.payService,
      data: request.toJson(),
    );
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) {
      throw const UnexpectedServerException('Respuesta inválida al procesar la compra.');
    }
    return PurchaseResponse.fromJson(data);
  }

  @override
  Future<TransactionTicket> getTicket(int folio) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiEndpoints.transactionTicket(folio),
    );
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) {
      throw const UnexpectedServerException('No se pudo obtener el comprobante.');
    }
    return TransactionTicket.fromJson(data);
  }
}
