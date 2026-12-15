import 'package:equatable/equatable.dart';

import '../../domain/models/app_user.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, failure }

class AuthState extends Equatable {
  final AuthStatus status;
  final AppUser? user;
  final String? message;

  const AuthState({this.status = AuthStatus.initial, this.user, this.message});

  @override
  List<Object?> get props => [status, user, message];
}
