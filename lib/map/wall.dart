import 'package:flame/components.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';

class Wall extends RectangleComponent {
  Wall({required super.position, required super.size})
      : super(anchor: Anchor.topLeft, paint: Paint()..color = Colors.transparent) {
    add(RectangleHitbox()..collisionType = CollisionType.passive);
    debugMode = false;
    debugColor = Colors.red;
  }
}