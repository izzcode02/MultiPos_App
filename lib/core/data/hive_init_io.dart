import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

Future<void> initHiveStorage() async {
  final directory = await getApplicationDocumentsDirectory();
  Hive.init(directory.path);
}
