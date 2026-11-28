import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:dahah/core/domain/connection/network_info.dart';

class NetworkInfoImpl implements NetworkInfo {
  final InternetConnection connectionChecker;

  NetworkInfoImpl(this.connectionChecker);

  @override
  Future<bool> get isConnected async {
    return await connectionChecker.hasInternetAccess;
  }
}
