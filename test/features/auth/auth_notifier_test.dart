import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luma_2/features/auth/data/auth_repository.dart';
import 'package:luma_2/features/auth/domain/user_model.dart';
import 'package:luma_2/features/auth/presentation/auth_notifier.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository mockRepo;
  late ProviderContainer container;

  const sampleUser = UserModel(
    id: 'user-1',
    email: 'fahri@luma.app',
    fullName: 'Fahri',
  );

  setUp(() {
    mockRepo = MockAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('checkSession transitions to authenticated when session exists', () async {
    when(() => mockRepo.checkSession()).thenAnswer((_) async => true);
    when(() => mockRepo.getCurrentUser()).thenReturn(sampleUser);

    await container.read(authStateProvider.notifier).checkSession();

    final state = container.read(authStateProvider);
    expect(state.status, AuthStatus.authenticated);
    expect(state.user, sampleUser);
  });

  test(
    'checkSession transitions to unauthenticated when no session exists',
    () async {
      when(() => mockRepo.checkSession()).thenAnswer((_) async => false);

      await container.read(authStateProvider.notifier).checkSession();

      final state = container.read(authStateProvider);
      expect(state.status, AuthStatus.unauthenticated);
      expect(state.user, isNull);
    },
  );

  test('login sets authenticated state on success and error on failure', () async {
    when(
      () => mockRepo.login(email: 'fahri@luma.app', password: 'secret'),
    ).thenAnswer((_) async => sampleUser);

    final ok = await container
        .read(authStateProvider.notifier)
        .login(email: 'fahri@luma.app', password: 'secret');

    expect(ok, isTrue);
    expect(container.read(authStateProvider).status, AuthStatus.authenticated);

    when(
      () => mockRepo.login(email: 'fahri@luma.app', password: 'wrong'),
    ).thenThrow(Exception('Email atau kata sandi salah.'));

    final fail = await container
        .read(authStateProvider.notifier)
        .login(email: 'fahri@luma.app', password: 'wrong');

    expect(fail, isFalse);
    final errorState = container.read(authStateProvider);
    expect(errorState.status, AuthStatus.unauthenticated);
    expect(errorState.errorMessage, 'Email atau kata sandi salah.');
  });

  test('register keeps user unauthenticated and exposes success message', () async {
    when(
      () => mockRepo.register(
        email: 'fahri@luma.app',
        password: 'password123',
        fullName: 'Fahri',
      ),
    ).thenAnswer((_) async => sampleUser);

    final ok = await container.read(authStateProvider.notifier).register(
          email: 'fahri@luma.app',
          password: 'password123',
          fullName: 'Fahri',
        );

    expect(ok, isTrue);
    final state = container.read(authStateProvider);
    expect(state.status, AuthStatus.unauthenticated);
    expect(state.successMessage, isNotNull);
  });

  test('updateFullName updates authenticated user and logout clears session', () async {
    when(() => mockRepo.checkSession()).thenAnswer((_) async => true);
    when(() => mockRepo.getCurrentUser()).thenReturn(sampleUser);
    await container.read(authStateProvider.notifier).checkSession();

    const updatedUser = UserModel(
      id: 'user-1',
      email: 'fahri@luma.app',
      fullName: 'Fahri Baru',
    );
    when(() => mockRepo.updateFullName('Fahri Baru'))
        .thenAnswer((_) async => updatedUser);

    final updated = await container
        .read(authStateProvider.notifier)
        .updateFullName('Fahri Baru');
    expect(updated, isTrue);
    expect(container.read(authStateProvider).user?.fullName, 'Fahri Baru');

    when(() => mockRepo.logout()).thenAnswer((_) async {});
    await container.read(authStateProvider.notifier).logout();

    expect(
      container.read(authStateProvider).status,
      AuthStatus.unauthenticated,
    );
    expect(container.read(authStateProvider).user, isNull);
  });
}
