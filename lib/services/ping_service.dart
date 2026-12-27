import 'dart:async';
import 'dart:io';

import '../config.dart';

class PingService {
  /// Returns TCP connect time in ms, or -1 on timeout / error.
  static Future<int> tcpPing(String host, int port,
      {Duration timeout = AppConfig.pingTimeout}) async {
    final sw = Stopwatch()..start();
    Socket? s;
    try {
      s = await Socket.connect(host, port, timeout: timeout);
      sw.stop();
      return sw.elapsedMilliseconds;
    } catch (_) {
      return -1;
    } finally {
      s?.destroy();
    }
  }

  /// Runs [tasks] with at most [concurrency] running at the same time.
  static Future<void> runPool(List<Future<void> Function()> tasks,
      {int concurrency = 8}) async {
    var index = 0;
    Future<void> worker() async {
      while (true) {
        final i = index++;
        if (i >= tasks.length) return;
        try {
          await tasks[i]();
        } catch (_) {}
      }
    }

    await Future.wait(List.generate(concurrency, (_) => worker()));
  }
}
