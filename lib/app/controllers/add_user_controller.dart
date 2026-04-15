import 'package:assign_123/app/data/repositories/user_repository.dart';
import 'package:assign_123/app/di/service_locator.dart';
import 'package:assign_123/app/services/connectivity_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final addUserControllerProvider =
    ChangeNotifierProvider.autoDispose<AddUserController>((ref) {
  final controller = AddUserController(
    userRepository: getIt<UserRepository>(),
    connectivityService: getIt<ConnectivityService>(),
  );
  return controller;
});

class AddUserSubmitResult {
  const AddUserSubmitResult({
    required this.localUserId,
    required this.name,
    required this.job,
    required this.serverId,
    required this.wasOnline,
    required this.message,
  });

  final int localUserId;
  final String name;
  final String job;
  final String? serverId;
  final bool wasOnline;
  final String message;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'localUserId': localUserId,
      'name': name,
      'job': job,
      'serverId': serverId,
      'wasOnline': wasOnline,
      'message': message,
    };
  }
}

class AddUserController extends ChangeNotifier {
  AddUserController({
    required this.userRepository,
    required this.connectivityService,
  });

  final UserRepository userRepository;
  final ConnectivityService connectivityService;

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final jobController = TextEditingController();

  bool isSubmitting = false;
  String? errorMessage;

  String? validateName(String? value) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return 'Name is required';
    }
    if (normalized.length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  String? validateJob(String? value) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return 'Job is required';
    }
    return null;
  }

  Future<Map<String, dynamic>?> submitFromForm() async {
    final formState = formKey.currentState;
    if (formState == null || !formState.validate()) {
      return null;
    }

    return submitUser(
      nameController.text.trim(),
      jobController.text.trim(),
    );
  }

  Future<Map<String, dynamic>?> submitUser(String name, String job) async {
    if (isSubmitting) {
      return null;
    }

    errorMessage = null;
    isSubmitting = true;
    notifyListeners();

    try {
      if (connectivityService.isConnected) {
        final serverId = await userRepository.createUserOnServer(name: name, job: job);
        final localUserId = await userRepository.saveUserAsSynced(
          name: name,
          job: job,
          serverId: serverId,
        );

        return AddUserSubmitResult(
          localUserId: localUserId,
          name: name,
          job: job,
          serverId: serverId,
          wasOnline: true,
          message: 'User created!',
        ).toMap();
      }

      final localUserId = await userRepository.saveUserAsPending(name: name, job: job);

      return AddUserSubmitResult(
        localUserId: localUserId,
        name: name,
        job: job,
        serverId: null,
        wasOnline: false,
        message: 'Saved offline - will sync when online',
      ).toMap();
    } catch (error) {
      errorMessage = 'Error: $error';
      return null;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    jobController.dispose();
    super.dispose();
  }
}
