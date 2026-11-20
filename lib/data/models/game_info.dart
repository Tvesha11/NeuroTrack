import 'package:flutter/cupertino.dart';

import 'domain.dart';

enum GameId { tapTempo, pathTilt, keyRhythm, sequenceRecall, symbolSprint, colorClash }

/// Static description of a task: what it is, how to play, what it measures.
class GameInfo {
  const GameInfo({
    required this.id,
    required this.title,
    required this.tagline,
    required this.domain,
    required this.gradient,
    required this.stage,
    required this.icon,
    required this.duration,
    required this.summary,
    required this.steps,
    required this.science,
  });

  final GameId id;
  final String title;
  final String tagline;
  final Domain domain;
  /// Tile, intro and results colours (the app palette).
  final List<Color> gradient;

  /// Colours used *inside* the task. Frozen at the values the task was
  /// validated with, so stimuli never change with the app's palette.
  final List<Color> stage;
  final IconData icon;
  final String duration;
  final String summary;
  final List<String> steps;
  final String science;
}

abstract final class Games {
  static const tapTempo = GameInfo(
    id: GameId.tapTempo,
    title: 'Tap Tempo',
    tagline: 'Finger-tapping rhythm',
    domain: Domain.movement,
    gradient: [Color(0xFF7CC8F7), Color(0xFF2464B8)],
    stage: [Color(0xFF62C6F5), Color(0xFF2F6FD6)],
    icon: CupertinoIcons.metronome,
    duration: '40 sec',
    summary: 'Tap two targets alternately with your index and middle finger — left hand first, then right.',
    steps: [
      'Rest your phone on a table in front of you.',
      'Use the index and middle finger of one hand.',
      'Tap the two circles alternately, as fast and as evenly as you can.',
      'Ten seconds for each hand.',
    ],
    science: 'Alternating finger tapping is one of the most sensitive phone-based measures of slowed movement '
        '(bradykinesia), used in large Parkinson’s studies such as mPower.',
  );

  static const pathTilt = GameInfo(
    id: GameId.pathTilt,
    title: 'Path Tilt',
    tagline: 'Steady-hand steering',
    domain: Domain.movement,
    gradient: [Color(0xFF79DCC6), Color(0xFF157368)],
    stage: [Color(0xFF64DDC4), Color(0xFF1B7A80)],
    icon: CupertinoIcons.scribble,
    duration: '40 sec',
    summary: 'Tilt your phone to keep a glowing ball on a winding path.',
    steps: [
      'Hold your phone flat in front of you with both hands.',
      'Tilt gently left and right to steer the ball.',
      'Keep it inside the path as the bends come towards you.',
    ],
    science: 'Steering while holding the phone lets the motion sensor capture fine tremor and differences between '
        'left and right control, without any extra hardware.',
  );

  static const keyRhythm = GameInfo(
    id: GameId.keyRhythm,
    title: 'Key Rhythm',
    tagline: 'Typing timing',
    domain: Domain.movement,
    gradient: [Color(0xFFA5DB7E), Color(0xFF237A45)],
    stage: [Color(0xFF8CC0F7), Color(0xFF2F62C4)],
    icon: CupertinoIcons.keyboard,
    duration: '60 sec',
    summary: 'Type two short phrases on NeuroTrack’s keyboard. We time each key press — never what you type elsewhere.',
    steps: [
      'Type the phrase shown, at your natural pace.',
      'Mistakes are fine — fix them or keep going.',
      'Two phrases and you are done.',
    ],
    science: 'The neuroQWERTY study (PhysioNet) showed that how long keys are held during ordinary typing can help '
        'distinguish early Parkinson’s disease from healthy typing.',
  );

  static const sequenceRecall = GameInfo(
    id: GameId.sequenceRecall,
    title: 'Sequence Recall',
    tagline: 'Spatial working memory',
    domain: Domain.cognition,
    gradient: [Color(0xFFFFD27A), Color(0xFFB5531C)],
    stage: [Color(0xFFFFC48A), Color(0xFFC2553A)],
    icon: CupertinoIcons.circle_grid_3x3_fill,
    duration: '1–2 min',
    summary: 'Watch tiles light up, then tap them back in the same order. Sequences grow as you succeed.',
    steps: [
      'Watch the tiles light up one by one.',
      'Tap them back in exactly the same order.',
      'Each success adds a tile. Two misses at a length ends the round.',
    ],
    science: 'Based on the Corsi block-tapping test — a classic measure of visuospatial working memory, which is '
        'often affected early in Alzheimer’s disease.',
  );

  static const symbolSprint = GameInfo(
    id: GameId.symbolSprint,
    title: 'Symbol Sprint',
    tagline: 'Go / no-go attention',
    domain: Domain.cognition,
    gradient: [Color(0xFFFFA9C2), Color(0xFFB83A66)],
    stage: [Color(0xFFFFA3BC), Color(0xFFB9436A)],
    icon: CupertinoIcons.bolt_fill,
    duration: '60 sec',
    summary: 'Tap as fast as you can whenever a shape appears — but hold back when you see the cross.',
    steps: [
      'Shapes appear one at a time in the centre.',
      'Tap anywhere as quickly as you can for every shape…',
      '…except the red cross. Then do nothing.',
    ],
    science: 'Go/no-go tasks measure sustained attention and response control. Variability in reaction time is an '
        'early marker in several neurodegenerative conditions.',
  );

  static const colorClash = GameInfo(
    id: GameId.colorClash,
    title: 'Colour Clash',
    tagline: 'Stroop interference',
    domain: Domain.cognition,
    gradient: [Color(0xFFFFBC92), Color(0xFFB04A5E)],
    stage: [Color(0xFFFFB592), Color(0xFFB0506A)],
    icon: CupertinoIcons.paintbrush_fill,
    duration: '60 sec',
    summary: 'Pick the colour of the ink, not the word. If “BLUE” is written in red, tap red.',
    steps: [
      'A colour word appears in a coloured ink.',
      'Tap the swatch that matches the ink colour.',
      'Ignore what the word says — that is the challenge.',
    ],
    science: 'The Stroop effect measures how well you override an automatic response — an executive function that '
        'changes in Parkinson’s, Alzheimer’s and multiple sclerosis.',
  );

  static const all = [tapTempo, pathTilt, keyRhythm, sequenceRecall, symbolSprint, colorClash];

  static GameInfo of(GameId id) => all.firstWhere((g) => g.id == id);
}
