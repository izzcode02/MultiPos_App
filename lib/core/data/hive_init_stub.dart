import 'package:hive_ce/hive.dart';

Future<void> initHiveStorage() async {
  Hive.init(null);
}
