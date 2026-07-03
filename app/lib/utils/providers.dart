import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database.dart';
import '../services/sync_service.dart';

final syncEventProvider = StreamProvider<SyncMessage>((ref) {
  return SyncService.instance.messageStream;
});

final tagNamesProvider = FutureProvider<Map<String, String>>((ref) async {
  final tags = await DatabaseService.instance.getAllTags();
  return {for (final t in tags) t.id: t.name};
});
