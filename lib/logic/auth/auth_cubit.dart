import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/auth_repository.dart';
import '../../services/network_service.dart';
import 'auth_state.dart';

import 'package:flutter/foundation.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;
  final NetworkService _networkService;

  AuthCubit(this._authRepository, this._networkService)
    : super(const AuthState());

  Future<void> checkSession() async {
    emit(const AuthState(status: AuthStatus.loading));

    try {
      final user = await _authRepository.getCurrentUser();

      emit(
        AuthState(
          status: user == null
              ? AuthStatus.unauthenticated
              : AuthStatus.authenticated,
          user: user,
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          message: 'Failed to restore session: $e',
        ),
      );
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    emit(const AuthState(status: AuthStatus.loading));

    debugPrint('LOGIN: started');
    debugPrint('LOGIN: email = ${email.trim()}');

    try {
      final connectivity = await _networkService.checkConnectivity();
      final connected = _networkService.isConnected(connectivity);

      debugPrint('LOGIN: connectivity = $connectivity');
      debugPrint('LOGIN: connected = $connected');

      if (!connected) {
        emit(
          const AuthState(
            status: AuthStatus.failure,
            message: 'No internet connection. Please check your network.',
          ),
        );
        return;
      }

      final user = await _authRepository.signIn(
        email: email,
        password: password,
      );

      debugPrint('LOGIN: user found = ${user != null}');

      if (user == null) {
        emit(
          const AuthState(
            status: AuthStatus.failure,
            message: 'Incorrect email or password.',
          ),
        );
        return;
      }

      debugPrint('LOGIN: emitting authenticated');

      emit(AuthState(status: AuthStatus.authenticated, user: user));
    } catch (e, stackTrace) {
      debugPrint('LOGIN ERROR: $e');
      debugPrint('$stackTrace');

      emit(AuthState(status: AuthStatus.failure, message: 'Login failed: $e'));
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    emit(const AuthState(status: AuthStatus.loading));

    try {
      final user = await _authRepository.register(
        fullName: fullName,
        email: email,
        password: password,
      );

      emit(
        AuthState(
          status: AuthStatus.authenticated,
          user: user,
          message: 'Account created successfully!',
        ),
      );
    } catch (e) {
      emit(
        AuthState(
          status: AuthStatus.failure,
          message: e.toString().contains('already exists')
              ? 'An account with this email already exists.'
              : 'Registration failed: $e',
        ),
      );
    }
  }

  Future<void> signOut() async {
    emit(const AuthState(status: AuthStatus.loading));

    try {
      await _authRepository.signOut();
      emit(const AuthState(status: AuthStatus.unauthenticated));
    } catch (e) {
      emit(AuthState(status: AuthStatus.failure, message: 'Logout failed: $e'));
    }
  }
}
