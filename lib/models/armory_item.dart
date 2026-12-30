import 'package:flutter/material.dart';

const int streakShieldPrice = 250;
const int maxStreakShields = 3;

class HeroFrameTrim {
  final String id;
  final String name;
  final String description;
  final int price;
  final Color color;

  const HeroFrameTrim({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.color,
  });

  bool get isFree => price == 0;
}

const heroFrameTrims = <HeroFrameTrim>[
  HeroFrameTrim(
    id: 'frame_bronze',
    name: 'Guild Bronze',
    description: 'Classic warm adventurer trim.',
    price: 0,
    color: Color(0xFFC99D63),
  ),
  HeroFrameTrim(
    id: 'frame_emerald',
    name: 'Ranger Emerald',
    description: 'Forest-forged jade filigree border.',
    price: 400,
    color: Color(0xFF38B764),
  ),
  HeroFrameTrim(
    id: 'frame_azure',
    name: 'Arcane Azure',
    description: 'Crystalline mana-infused hero trim.',
    price: 450,
    color: Color(0xFF38B7E8),
  ),
  HeroFrameTrim(
    id: 'frame_royal',
    name: 'Sovereign Gold',
    description: 'Radiant gilded frame for master heroes.',
    price: 700,
    color: Color(0xFFF4B41B),
  ),
];

HeroFrameTrim heroFrameFor(String id) {
  for (final frame in heroFrameTrims) {
    if (frame.id == id) return frame;
  }
  return heroFrameTrims.first;
}
