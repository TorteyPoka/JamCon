import 'dart:math';

/// Payment placeholder. No money moves.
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

  /// Charges [amount] with [method] and returns the transaction id.
  /// TODO(bKash Merchant): open the gateway's checkout. Card details must go
  /// straight to the gateway and never through JamCon's own servers.
  Future<String> pay({required String method, required int amount}) async {
    await Future.delayed(const Duration(milliseconds: 700));
    return 'DEMO${100000 + Random().nextInt(900000)}';
  }
}
