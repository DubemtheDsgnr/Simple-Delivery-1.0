import 'package:sd_core/sd_core.dart';

/// Rider side: setup, offers, jobs and money.
abstract interface class RiderApi {
  Future<RiderSetup> setup();
  Future<void> submitIdentity({required String bvn, required String licenceFront, required String licenceBack, required String selfie});
  Future<void> submitVehicle({required String type, required String plate, required String model});

  /// Returns the account name from the bank. Throws [ApiErrorCodes.bvnMismatch]
  /// when the account isn't in the rider's name.
  Future<String> submitPayout({required String bank, required String accountNumber});
  Future<void> grantPermissions();

  /// The next job near an online rider.
  Future<JobOffer> nextOffer();
  Future<void> accept(JobOffer offer);
  Future<void> propose(JobOffer offer, Kobo price);

  /// Checks the recipient GridCode the sender wrote on the package.
  Future<void> verifyRecipientCode(String jobId, String code);

  /// Closes the job. Throws [ApiErrorCodes.pinWrong]. Returns the payout,
  /// paid to the wallet straight away.
  Future<Kobo> completeWithPin(String jobId, String pin);

  Future<Wallet> wallet();

  /// Sends money to the payout account; a flat ₦50 fee applies.
  /// Throws [ApiErrorCodes.insufficientFunds].
  Future<WalletTxn> withdraw(Kobo amount);

  Future<List<Delivery>> jobs();
}
