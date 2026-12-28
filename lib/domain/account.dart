class Account {
  const Account(this.id, this.name, this.email, {this.recovering = false});
  final String id, name, email;
  final bool recovering;
}

abstract interface class AuthRepository {
  Stream<Account?> get session;
  Future<void> signIn(String email, String password);
  Future<bool> register(String email, String password, String name);
  Future<void> sendReset(String email);
  Future<void> setPassword(String password);
  Future<void> signOut();
}
