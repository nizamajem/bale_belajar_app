import 'package:flutter/material.dart';
import 'onboarding_question_models.dart';

enum LearningWorld {
  inggris('INGGRIS'),
  korea('KOREAN-LEARNING');

  const LearningWorld(this.payload);
  final String payload;
}

const learningWorldQuestion = OnboardingQuestion<LearningWorld>(
  id: 'learning_world',
  title: 'Bahasa apa yang ingin kamu pelajari?',
  goal: 'Menentukan bahasa pertama.',
  kind: OnboardingQuestionKind.singleChoice,
  helperText: 'Pilih bahasa pertama. Kamu bisa belajar keduanya kapan saja.',
  afterSelectionMessage: 'Yuk, mulai perjalanan belajarmu!',
  options: [
    OnboardingOption(
      value: LearningWorld.inggris,
      label: 'Bahasa Inggris',
      description:
          'Perkaya kosakata bahasa Inggris untuk kegiatan sehari-hari.',
      illustration: 'assets/mascot/splash.png',
      character: 'Belo si teman belajar',
      exampleMission: 'Kenali kata dan ungkapan bahasa Inggris sehari-hari.',
      icon: Icons.language_rounded,
    ),
    OnboardingOption(
      value: LearningWorld.korea,
      label: 'Bahasa Korea',
      description:
          'Belajar Hangul, kosakata, dan tata bahasa hingga persiapan TOPIK.',
      illustration: 'assets/mascot/splash.png',
      character: 'Belo si teman belajar',
      exampleMission: 'Mulai membaca dan menulis huruf Hangul.',
      icon: Icons.translate_rounded,
    ),
  ],
);
