import 'dart:math' as math;

double dewPoint(double tempC, double humidity) {
  const a = 17.625, b = 243.04;
  final g = math.log(humidity / 100) + a * tempC / (b + tempC);
  return b * g / (a - g);
}
