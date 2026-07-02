class LoginState {
  final bool isLoading;
  final bool obscurePassword;

  const LoginState({this.isLoading = false, this.obscurePassword = true});

  LoginState copyWith({bool? isLoading, bool? obscurePassword}) {
    return LoginState(
      isLoading: isLoading ?? this.isLoading,
      obscurePassword: obscurePassword ?? this.obscurePassword,
    );
  }
}
