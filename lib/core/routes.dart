import 'package:flutter/material.dart';
import 'package:teste_recurso/features/loadView.dart';
class Routes {
  static const String loadView = '/loadView';

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      loadView: (context) => const LoadView(),
    };
  }
}