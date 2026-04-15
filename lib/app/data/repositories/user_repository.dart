import 'package:assign_123/app/data/local/daos/user_dao.dart';
import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:assign_123/app/data/models/user_model.dart';
import 'package:assign_123/app/services/api_client.dart';

class UserRepository {
  UserRepository({
    required this.apiClient,
    required this.database,
    required this.userDao,
  });

  final ApiClient apiClient;
  final AppDatabase database;
  final UserDao userDao;

  Future<UsersPageResult> getUsers(int page) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      '/users',
      queryParameters: <String, dynamic>{'page': page},
    );

    final raw = response.data ?? <String, dynamic>{};
    final users = ((raw['data'] as List<dynamic>?) ?? <dynamic>[])
        .map((item) => UserModel.fromJson(item as Map<String, dynamic>))
        .toList();

    return UsersPageResult(
      page: (raw['page'] as num?)?.toInt() ?? page,
      totalPages: (raw['total_pages'] as num?)?.toInt() ?? page,
      users: users,
    );
  }

  Future<String?> createUserOnServer({
    required String name,
    required String job,
  }) async {
    final response = await apiClient.dio.post<Map<String, dynamic>>(
      '/users',
      data: <String, dynamic>{
        'name': name,
        'job': job,
      },
    );

    final payload = response.data ?? <String, dynamic>{};
    final serverId = payload['id'];
    return serverId?.toString();
  }

  Future<int> saveUserAsSynced({
    required String name,
    required String job,
    required String? serverId,
  }) {
    return userDao.insertUser(
      serverId: serverId,
      name: name,
      job: job,
      syncStatus: 'synced',
    );
  }

  Future<int> saveUserAsPending({
    required String name,
    required String job,
  }) {
    return userDao.insertUser(
      name: name,
      job: job,
      syncStatus: 'pending',
    );
  }

  Future<List<User>> getPendingUsers() => userDao.getPendingUsers();

  Future<List<User>> getLocalUsers() => userDao.getAllUsers();

  Future<int> updateUserServerId({
    required int localUserId,
    required String serverId,
  }) {
    return userDao.updateUserServerId(localUserId: localUserId, serverId: serverId);
  }
}
