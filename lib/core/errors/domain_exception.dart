/// Typed financial & domain exceptions enforced before any database commit.
sealed class DomainException implements Exception {
  const DomainException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class InvalidAmountException extends DomainException {
  const InvalidAmountException([
    super.message = 'Amount must be greater than zero.',
  ]);
}

final class AmountOverflowException extends DomainException {
  const AmountOverflowException([
    super.message = 'Amount exceeds the maximum supported limit.',
  ]);
}

final class SameAccountTransferException extends DomainException {
  const SameAccountTransferException([
    super.message = 'Source and destination accounts must be different.',
  ]);
}

final class CrossBookViolationException extends DomainException {
  const CrossBookViolationException([
    super.message = 'Operations cannot mix accounts or records across books.',
  ]);
}

final class NegativePrincipalException extends DomainException {
  const NegativePrincipalException([
    super.message = 'Amount exceeds the remaining active principal.',
  ]);
}

final class LastBookDeletionException extends DomainException {
  const LastBookDeletionException([
    super.message = 'You must keep at least one active book.',
  ]);
}

final class LastAccountArchiveException extends DomainException {
  const LastAccountArchiveException([
    super.message = 'You must keep at least one active account in this book.',
  ]);
}

final class AccountHasTransactionsException extends DomainException {
  const AccountHasTransactionsException([
    super.message = 'Accounts with transactions can be archived, not deleted.',
  ]);
}

final class DuplicateNameException extends DomainException {
  const DuplicateNameException(super.message);
}
