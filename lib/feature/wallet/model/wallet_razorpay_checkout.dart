/// Razorpay checkout payload returned by
/// `POST .../wallet/razorpay/create-order` (amount is always in paise).
class WalletRazorpayCheckout {
  final String orderId;
  final String key;
  final int amountPaise;

  const WalletRazorpayCheckout({
    required this.orderId,
    required this.key,
    required this.amountPaise,
  });

  static WalletRazorpayCheckout? tryParse(
    Map<String, dynamic> content,
    double requestedRupees,
  ) {
    final String orderId = (content['order_id'] ??
            content['razorpay_order_id'] ??
            content['id'])
        .toString();
    final String key =
        (content['key'] ?? content['key_id'] ?? '').toString();

    if (orderId.isEmpty || key.isEmpty) {
      return null;
    }

    final dynamic rawAmount = content['amount'] ??
        content['amount_paise'] ??
        content['amount_in_subunits'];

    int amountPaise;
    if (rawAmount is num) {
      amountPaise = _resolveAmountPaise(rawAmount, requestedRupees);
    } else {
      amountPaise = (requestedRupees * 100).round();
    }

    return WalletRazorpayCheckout(
      orderId: orderId,
      key: key,
      amountPaise: amountPaise,
    );
  }

  /// Server may return paise (preferred, same as registration ₹69 → `6900`)
  /// or rupees; align with the requested recharge amount when ambiguous.
  static int _resolveAmountPaise(num serverAmount, double requestedRupees) {
    final double a = serverAmount.toDouble();
    final double expectedPaise = requestedRupees * 100;

    if ((a - expectedPaise).abs() < 1) {
      return a.round();
    }
    if ((a - requestedRupees).abs() < 0.01) {
      return (a * 100).round();
    }
    if (a >= 100) {
      return a.round();
    }
    return expectedPaise.round();
  }
}