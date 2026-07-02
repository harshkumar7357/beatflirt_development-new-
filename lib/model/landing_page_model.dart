import 'package:flutter/material.dart';

class PlanModel {
  final String name, price, period, tag, fee;
  final List<String> features, missing;
  final Color color;
  final bool popular;
  const PlanModel({
    required this.name,
    required this.price,
    required this.period,
    required this.tag,
    required this.fee,
    required this.features,
    required this.missing,
    required this.color,
    required this.popular,
  });
}

class CountryCode {
  final String name, code;
  const CountryCode(this.name, this.code);
}
