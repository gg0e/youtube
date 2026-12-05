import 'dart:math' as math;

import 'personal_lab.dart';

/// A tiny logistic-regression model trained on YOUR own logged videos.
/// Label = a video beat your channel's median views-per-hour.
class TrainedModel {
  TrainedModel(this.weights, this.names, this.lenMean, this.lenStd, this.n, this.auc);
  final List<double> weights; // last entry is the bias
  final List<String> names; // feature names (same order, no bias)
  final double lenMean, lenStd, auc;
  final int n;

  bool get usable => n >= 6;
}

class Prediction {
  Prediction(this.probability, this.drivers);
  final double probability; // 0..1
  final List<(String name, double effect)> drivers; // signed contribution
}

const _hourBuckets = ['ليل', 'صباح', 'ظهر', 'مساء'];

String _bucket(int h) => h < 6 ? 'ليل' : h < 12 ? 'صباح' : h < 18 ? 'ظهر' : 'مساء';

double _sig(double z) => 1 / (1 + math.exp(-z));

/// Trains / runs the predictor entirely on-device.
class Predictor {
  static List<String> featureNames() => [
        for (final h in hookOptions) 'خطّاف: $h',
        for (final t in thumbOptions) 'صورة: $t',
        'الطول',
        for (final b in _hourBuckets) 'وقت: $b',
      ];

  static List<double> _features(String hook, String thumb, int lengthMin, int postHour, double lenMean, double lenStd) => [
        for (final h in hookOptions) hook == h ? 1.0 : 0.0,
        for (final t in thumbOptions) thumb == t ? 1.0 : 0.0,
        lenStd == 0 ? 0.0 : (lengthMin - lenMean) / lenStd,
        for (final b in _hourBuckets) _bucket(postHour) == b ? 1.0 : 0.0,
      ];

  static TrainedModel train(List<LabEntry> es) {
    final names = featureNames();
    final lens = [for (final e in es) e.lengthMin.toDouble()];
    final lenMean = lens.isEmpty ? 0 : lens.reduce((a, b) => a + b) / lens.length;
    final lenStd = lens.length < 2 ? 1.0 : math.sqrt(lens.map((x) => (x - lenMean) * (x - lenMean)).reduce((a, b) => a + b) / lens.length);
    if (es.length < 6) return TrainedModel(List.filled(names.length + 1, 0), names, lenMean.toDouble(), lenStd == 0 ? 1 : lenStd, es.length, 0.5);

    final vph = [for (final e in es) e.viewsPerHour]..sort();
    final median = vph[vph.length ~/ 2];
    final X = [for (final e in es) _features(e.hook, e.thumb, e.lengthMin, e.postHour, lenMean.toDouble(), lenStd == 0 ? 1 : lenStd)];
    final y = [for (final e in es) e.viewsPerHour > median ? 1.0 : 0.0];

    final d = names.length;
    final w = List<double>.filled(d + 1, 0); // +bias
    const lr = 0.3;
    final lambda = 1.0 / es.length;
    for (var it = 0; it < 600; it++) {
      final grad = List<double>.filled(d + 1, 0);
      for (var i = 0; i < es.length; i++) {
        var z = w[d];
        for (var j = 0; j < d; j++) {
          z += w[j] * X[i][j];
        }
        final err = _sig(z) - y[i];
        for (var j = 0; j < d; j++) {
          grad[j] += err * X[i][j];
        }
        grad[d] += err;
      }
      for (var j = 0; j < d; j++) {
        w[j] -= lr * (grad[j] / es.length + lambda * w[j]);
      }
      w[d] -= lr * grad[d] / es.length;
    }

    // training AUC (rough, in-sample): share of winner>loser pairs ranked correctly
    final scores = [for (var i = 0; i < es.length; i++) (_predictRaw(w, X[i]), y[i])];
    var pairs = 0;
    var correct = 0.0;
    for (final a in scores) {
      for (final b in scores) {
        if (a.$2 == 1 && b.$2 == 0) {
          pairs++;
          if (a.$1 > b.$1) correct += 1;
          if (a.$1 == b.$1) correct += 0.5;
        }
      }
    }
    final auc = pairs == 0 ? 0.5 : correct / pairs;
    return TrainedModel(w, names, lenMean.toDouble(), lenStd == 0 ? 1 : lenStd, es.length, auc.toDouble());
  }

  static double _predictRaw(List<double> w, List<double> x) {
    var z = w[x.length];
    for (var j = 0; j < x.length; j++) {
      z += w[j] * x[j];
    }
    return z;
  }

  static Prediction predict(TrainedModel m, {required String hook, required String thumb, required int lengthMin, required int postHour}) {
    final x = _features(hook, thumb, lengthMin, postHour, m.lenMean, m.lenStd);
    final z = _predictRaw(m.weights, x);
    final drivers = <(String, double)>[];
    for (var j = 0; j < x.length; j++) {
      final effect = m.weights[j] * x[j];
      if (x[j] != 0 && effect.abs() > 0.05) drivers.add((m.names[j], effect));
    }
    drivers.sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));
    return Prediction(_sig(z), drivers.take(5).toList());
  }
}
