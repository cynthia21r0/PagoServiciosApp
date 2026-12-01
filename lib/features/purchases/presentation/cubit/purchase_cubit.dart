import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/purchase_repository_impl.dart';
import '../../domain/entities/purchase_entities.dart';

class PurchaseState extends Equatable {
  const PurchaseState({
    required this.idempotencyKey,
    this.isSubmitting = false,
    this.outcomeType,
    this.response,
    this.lastRequest,
    this.message,
    this.providerCode,
    this.ticket,
    this.isLoadingTicket = false,
  });

  final String idempotencyKey;
  final bool isSubmitting;
  final TransactionOutcomeType? outcomeType;
  final PurchaseResponse? response;
  final PurchaseRequest? lastRequest;
  final String? message;
  final String? providerCode;
  final TransactionTicket? ticket;
  final bool isLoadingTicket;

  bool get canVerifyStatus =>
      !isSubmitting &&
      lastRequest != null &&
      (outcomeType == TransactionOutcomeType.timeout ||
          outcomeType == TransactionOutcomeType.pending);

  PurchaseState copyWith({
    String? idempotencyKey,
    bool? isSubmitting,
    TransactionOutcomeType? outcomeType,
    PurchaseResponse? response,
    PurchaseRequest? lastRequest,
    String? message,
    String? providerCode,
    TransactionTicket? ticket,
    bool? isLoadingTicket,
    bool clearOutcome = false,
  }) {
    return PurchaseState(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      outcomeType: clearOutcome ? null : (outcomeType ?? this.outcomeType),
      response: clearOutcome ? null : (response ?? this.response),
      lastRequest: lastRequest ?? this.lastRequest,
      message: clearOutcome ? null : (message ?? this.message),
      providerCode: clearOutcome ? null : (providerCode ?? this.providerCode),
      ticket: clearOutcome ? null : (ticket ?? this.ticket),
      isLoadingTicket: isLoadingTicket ?? this.isLoadingTicket,
    );
  }

  @override
  List<Object?> get props => [
        idempotencyKey,
        isSubmitting,
        outcomeType,
        response,
        lastRequest,
        message,
        providerCode,
        ticket,
        isLoadingTicket,
      ];
}

class PurchaseCubit extends Cubit<PurchaseState> {
  PurchaseCubit({
    required ExecutePurchaseUseCase executePurchaseUseCase,
    required GetTicketUseCase getTicketUseCase,
    Uuid? uuid,
  })  : _executePurchase = executePurchaseUseCase,
        _getTicket = getTicketUseCase,
        _uuid = uuid ?? const Uuid(),
        super(PurchaseState(idempotencyKey: (uuid ?? const Uuid()).v4()));

  final ExecutePurchaseUseCase _executePurchase;
  final GetTicketUseCase _getTicket;
  final Uuid _uuid;

  void startNewIntent() {
    if (state.isSubmitting) return;
    emit(PurchaseState(idempotencyKey: _uuid.v4()));
  }

  void reset() {
    emit(PurchaseState(idempotencyKey: _uuid.v4()));
  }

  Future<void> submitPurchase({
    required String numeroCuenta,
    required String idProducto,
    required String idServicio,
    required String telefonoOreferencia,
    double? monto,
    required String passwordOPin,
  }) async {
    if (state.isSubmitting) return;

    final request = PurchaseRequest(
      numeroCuenta: numeroCuenta,
      idProducto: idProducto,
      idServicio: idServicio,
      telefonoOreferencia: telefonoOreferencia,
      monto: monto,
      passwordOPin: passwordOPin,
      claveIdempotencia: state.idempotencyKey,
    );

    await _send(request);
  }

  Future<void> verifyRealStatus() async {
    final req = state.lastRequest;
    if (req == null || state.isSubmitting) return;
    await _send(req);
  }

  Future<void> _send(PurchaseRequest request) async {
    emit(state.copyWith(
      isSubmitting: true,
      lastRequest: request,
      clearOutcome: true,
    ));

    try {
      final result = await _executePurchase(request);
      if (result.isSuccessful) {
        emit(state.copyWith(
          isSubmitting: false,
          outcomeType: TransactionOutcomeType.success,
          response: result,
          message: result.mensaje.isNotEmpty
              ? result.mensaje
              : 'Compra aplicada exitosamente.',
        ));
      } else {
        emit(state.copyWith(
          isSubmitting: false,
          outcomeType: TransactionOutcomeType.pending,
          response: result,
          message: result.mensaje.isNotEmpty
              ? result.mensaje
              : 'La operación quedó pendiente de conciliación. Verifica su estado antes de intentar nuevamente.',
        ));
      }
    } on RequestTimeoutException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.timeout,
        message:
            '${e.message} No significa que haya fallado: usa "Verificar estado real" con la misma clave para evitar un cargo duplicado.',
      ));
    } on ProviderRejectedException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.rejected,
        message: _sanitizeRejectionMessage(e.message, e.providerCode),
        providerCode: e.providerCode,
      ));
    } on ProviderUnavailableException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.communicationError,
        message: e.message,
      ));
    } on NetworkException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.communicationError,
        message: e.message,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.rejected,
        message: _sanitizeRejectionMessage(e.message, null),
      ));
    } catch (_) {
      emit(state.copyWith(
        isSubmitting: false,
        outcomeType: TransactionOutcomeType.communicationError,
        message: 'Error inesperado al procesar la compra.',
      ));
    }
  }

  Future<TransactionTicket?> loadTicket(int folio) async {
    emit(state.copyWith(isLoadingTicket: true));
    try {
      final ticket = await _getTicket(folio);
      emit(state.copyWith(isLoadingTicket: false, ticket: ticket));
      return ticket;
    } on AppException catch (e) {
      emit(state.copyWith(isLoadingTicket: false, message: e.message));
      return null;
    } catch (_) {
      emit(state.copyWith(isLoadingTicket: false));
      return null;
    }
  }

  String _sanitizeRejectionMessage(String message, String? providerCode) {
    final trimmed = message.trim();
    final lower = trimmed.toLowerCase();
    if (providerCode == '55' ||
        lower.contains('validips') ||
        lower.contains('validationcompleted=false') ||
        lower.contains('isvalid=false')) {
      return 'La compra fue rechazada por el proveedor por restricción de origen (IP no autorizada). No se realizó ningún cargo a tu cuenta.';
    }
    if (trimmed.startsWith('{') && trimmed.contains('=')) {
      return 'La compra fue rechazada por el proveedor. No se realizó ningún cargo a tu cuenta.';
    }
    return trimmed.isNotEmpty
        ? trimmed
        : 'La compra fue rechazada por el proveedor.';
  }
}
