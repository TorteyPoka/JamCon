/// Payment placeholder.
/// TODO(bKash Merchant): integrate the merchant / payment gateway API.
class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  /// Currently only checks the TrxID format.
  /// Later: verify the transaction with the bKash/Nagad/Rocket API.
  Future<bool> verifyTransaction(String trxId, int amount) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return trxId.trim().length >= 6;
  }
}
