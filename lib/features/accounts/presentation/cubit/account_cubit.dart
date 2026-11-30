import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/account_repository.dart';

class AccountState extends Equatable {
  const AccountState({
    this.accounts = const [],
    this.selectedAccount,
    this.isLoading = false,
    this.errorMessage,
  });

  final List<BankAccount> accounts;
  final BankAccount? selectedAccount;
  final bool isLoading;
  final String? errorMessage;

  AccountState copyWith({
    List<BankAccount>? accounts,
    BankAccount? selectedAccount,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AccountState(
      accounts: accounts ?? this.accounts,
      selectedAccount: selectedAccount ?? this.selectedAccount,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [accounts, selectedAccount, isLoading, errorMessage];
}

class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this._repository) : super(const AccountState());

  final AccountRepository _repository;

  Future<void> loadAccounts({bool force = false}) async {
    if (state.isLoading) return;
    if (!force && state.accounts.isNotEmpty) return;

    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final list = await _repository.getMyAccounts();
      BankAccount? selected = state.selectedAccount;
      if (selected != null) {
        selected = list.where((a) => a.numeroCuenta == selected!.numeroCuenta).firstOrNull;
      }
      selected ??= list.where((a) => a.isActive).firstOrNull ?? list.firstOrNull;
      emit(state.copyWith(
        accounts: list,
        selectedAccount: selected,
        isLoading: false,
      ));
    } on AppException catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.message));
    } catch (_) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'No se pudieron consultar tus cuentas.',
      ));
    }
  }

  void selectAccount(BankAccount account) {
    emit(state.copyWith(selectedAccount: account));
  }

  void reset() {
    emit(const AccountState());
  }
}
