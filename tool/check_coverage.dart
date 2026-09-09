// カバレッジのしきい値チェック。
//
//   dart run tool/check_coverage.dart [しきい値] [lcov のパス]
//
// 既定は 80% / coverage/lcov.info。下回ったら非0で終了する。
import 'dart:io';

class FileCoverage {
  FileCoverage(this.path);

  final String path;
  int found = 0;
  int hit = 0;

  double get rate => found == 0 ? 1.0 : hit / found;
}

void main(List<String> args) {
  final threshold = double.tryParse(args.isNotEmpty ? args[0] : '') ?? 80.0;
  final lcovPath = args.length > 1 ? args[1] : 'coverage/lcov.info';

  final file = File(lcovPath);
  if (!file.existsSync()) {
    stderr.writeln('カバレッジが見つかりません: $lcovPath');
    stderr.writeln('先に `flutter test --coverage` を実行してください。');
    exit(2);
  }

  final files = <String, FileCoverage>{};
  FileCoverage? current;

  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final path = line.substring(3).replaceAll('\\', '/');
      current = files.putIfAbsent(path, () => FileCoverage(path));
    } else if (line.startsWith('DA:') && current != null) {
      final parts = line.substring(3).split(',');
      if (parts.length < 2) continue;
      final count = int.tryParse(parts[1]) ?? 0;
      current.found++;
      if (count > 0) current.hit++;
    } else if (line == 'end_of_record') {
      current = null;
    }
  }

  if (files.isEmpty) {
    stderr.writeln('カバレッジの記録が空です: $lcovPath');
    exit(2);
  }

  final totalFound = files.values.fold(0, (sum, f) => sum + f.found);
  final totalHit = files.values.fold(0, (sum, f) => sum + f.hit);
  final total = totalFound == 0 ? 100.0 : totalHit / totalFound * 100;

  final sorted = files.values.toList()
    ..sort((a, b) => a.rate.compareTo(b.rate));

  stdout.writeln('カバレッジの低い順:');
  for (final f in sorted.take(10)) {
    final percent = (f.rate * 100).toStringAsFixed(1).padLeft(6);
    stdout.writeln('  $percent%  ${f.hit}/${f.found}  ${f.path}');
  }

  stdout.writeln('');
  stdout.writeln('合計: ${total.toStringAsFixed(2)}% '
      '($totalHit/$totalFound 行, ${files.length} ファイル)');
  stdout.writeln('しきい値: ${threshold.toStringAsFixed(2)}%');

  if (total + 1e-9 < threshold) {
    stderr.writeln('');
    stderr.writeln('カバレッジがしきい値を下回りました。');
    exit(1);
  }

  stdout.writeln('OK');
}
