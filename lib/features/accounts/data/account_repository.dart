import 'package:equatable/equatable.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/dio_client.dart';

class BankAccount extends Equatable {
  const BankAccount({
    required this.id,
    required this.numeroCuenta,
    required this.saldo,
    required this.estatus,
  });

  final int id;
  final String numeroCuenta;
  final double saldo;
  final String estatus;

  bool get isActive => estatus.toUpperCase() == 'ACTIVA';

  factory BankAccount.fromJson(Map<String, dynamic> json) => BankAccount(
        id: (json['id'] as num?)?.toInt() ?? 0,
        numeroCuenta: json['numeroCuenta']?.toString() ?? '',
        saldo: (json['saldo'] as num?)?.toDouble() ?? 0.0,
        estatus: json['estatus']?.toString() ?? 'INACTIVA',
      );

  @override
  List<Object?> get props => [id, numeroCuenta, saldo, estatus];
}

abstract class AccountRepository {
  Future<List<BankAccount>> getMyAccounts();
}

class AccountRepositoryImpl implements AccountRepository {
  const AccountRepositoryImpl(this._client);

  final DioClient _client;

  @override
  Future<List<BankAccount>> getMyAccounts() async {
    final response = await _client.get<List<dynamic>>(ApiEndpoints.myAccounts);
    final raw = response.data ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(BankAccount.fromJson)
        .toList();
  }
}
