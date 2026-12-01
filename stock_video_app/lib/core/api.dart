import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Set at build time: flutter run --dart-define=WORKER_URL=https://<name>.workers.dev
const workerUrl = String.fromEnvironment('WORKER_URL', defaultValue: 'http://10.0.2.2:8787');

final dioProvider = Provider<Dio>((_) => Dio(BaseOptions(baseUrl: workerUrl)));

class VideoApi {
  VideoApi(this._dio);
  final Dio _dio;

  Future<List<dynamic>> search({String q = '', String category = '', int page = 1}) async {
    final res = await _dio.get('/search', queryParameters: {'q': q, 'category': category, 'page': page});
    return (res.data['hits'] as List<dynamic>);
  }
}

final videoApiProvider = Provider((ref) => VideoApi(ref.watch(dioProvider)));
