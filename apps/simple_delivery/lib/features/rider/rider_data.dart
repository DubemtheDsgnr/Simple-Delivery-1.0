import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sd_core/sd_core.dart';

import '../../core/providers.dart';

final riderSetupProvider = FutureProvider.autoDispose<RiderSetup>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(riderApiProvider).setup();
});

final walletProvider = FutureProvider.autoDispose<Wallet>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(riderApiProvider).wallet();
});

final riderJobsProvider = FutureProvider.autoDispose<List<Delivery>>((ref) {
  ref.watch(currentUserProvider);
  return ref.watch(riderApiProvider).jobs();
});

/// Online or offline. Only a ready rider can go online.
class OnlineController extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final onlineProvider = NotifierProvider<OnlineController, bool>(OnlineController.new);

/// The stages of one job, in order.
enum JobStage { recipientCode, confirm, pickupPhoto, enRoute, arrived, dropPhoto, pin, delivered }

class JobState {
  const JobState({this.offer, this.stage = JobStage.recipientCode, this.payout, this.pickupPhoto, this.dropPhoto});
  final JobOffer? offer;
  final JobStage stage;
  final Kobo? payout;
  final String? pickupPhoto;
  final String? dropPhoto;

  JobState copyWith({JobOffer? offer, JobStage? stage, Kobo? payout, String? pickupPhoto, String? dropPhoto}) => JobState(
        offer: offer ?? this.offer,
        stage: stage ?? this.stage,
        payout: payout ?? this.payout,
        pickupPhoto: pickupPhoto ?? this.pickupPhoto,
        dropPhoto: dropPhoto ?? this.dropPhoto,
      );
}

/// The job in hand. Survives moving between the job screens.
class JobController extends Notifier<JobState> {
  @override
  JobState build() => const JobState();

  void start(JobOffer offer) => state = JobState(offer: offer);
  void go(JobStage s) => state = state.copyWith(stage: s);
  void setPickupPhoto(String p) => state = state.copyWith(pickupPhoto: p);
  void setDropPhoto(String p) => state = state.copyWith(dropPhoto: p);

  /// Throws on a wrong PIN.
  Future<void> completeWithPin(String pin) async {
    final payout = await ref.read(riderApiProvider).completeWithPin(state.offer!.id, pin);
    state = state.copyWith(stage: JobStage.delivered, payout: payout);
    ref.read(sessionProvider.notifier).markActive();
    ref.invalidate(walletProvider);
    ref.invalidate(riderJobsProvider);
  }

  void finish() => state = const JobState();
}

final jobProvider = NotifierProvider<JobController, JobState>(JobController.new);
