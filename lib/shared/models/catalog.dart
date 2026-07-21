import 'package:flutter/material.dart';

class SubjectSummary {
  const SubjectSummary(
      {required this.id,
      required this.name,
      required this.color,
      required this.questionCount,
      required this.completed,
      required this.accuracy});
  final String id;
  final String name;
  final Color color;
  final int questionCount;
  final int completed;
  final int accuracy;
  int get completion =>
      questionCount == 0 ? 0 : (completed * 100 ~/ questionCount);
}

const sampleSubjects = <SubjectSummary>[
  SubjectSummary(
      id: 'microbiology',
      name: 'Microbiology',
      color: Color(0xFF007C91),
      questionCount: 920,
      completed: 304,
      accuracy: 76),
  SubjectSummary(
      id: 'pathology',
      name: 'Pathology',
      color: Color(0xFF9A4C7A),
      questionCount: 1100,
      completed: 122,
      accuracy: 69),
  SubjectSummary(
      id: 'pharmacology',
      name: 'Pharmacology',
      color: Color(0xFF7A5FB0),
      questionCount: 860,
      completed: 80,
      accuracy: 72),
  SubjectSummary(
      id: 'medicine',
      name: 'Medicine',
      color: Color(0xFFB55D37),
      questionCount: 1600,
      completed: 0,
      accuracy: 0),
  SubjectSummary(
      id: 'surgery',
      name: 'Surgery',
      color: Color(0xFF3E7B62),
      questionCount: 1280,
      completed: 0,
      accuracy: 0),
  SubjectSummary(
      id: 'psm',
      name: 'Community Medicine',
      color: Color(0xFFB28A26),
      questionCount: 700,
      completed: 0,
      accuracy: 0),
  SubjectSummary(
      id: 'anatomy',
      name: 'Anatomy',
      color: Color(0xFF796DCC),
      questionCount: 580,
      completed: 0,
      accuracy: 0),
  SubjectSummary(
      id: 'physiology',
      name: 'Physiology',
      color: Color(0xFF358A77),
      questionCount: 640,
      completed: 0,
      accuracy: 0),
  SubjectSummary(
      id: 'biochemistry',
      name: 'Biochemistry',
      color: Color(0xFFC65A55),
      questionCount: 490,
      completed: 0,
      accuracy: 0),
];

class CatalogItem {
  const CatalogItem(this.name, this.questions,
      {this.completed = 0,
      this.accuracy = 0,
      this.minutes = 0,
      this.bookmarks = 0});
  final String name;
  final int questions;
  final int completed;
  final int accuracy;
  final int minutes;
  final int bookmarks;
}

const microbiologyModules = [
  CatalogItem('Blood & lymphoreticular', 130, completed: 38, accuracy: 76),
  CatalogItem('Cardiovascular system', 96, completed: 31, accuracy: 81),
  CatalogItem('Gastrointestinal tract', 118, completed: 24, accuracy: 71),
  CatalogItem('Hepatobiliary system', 82, completed: 12, accuracy: 67),
  CatalogItem('Respiratory system', 105, completed: 40, accuracy: 78),
  CatalogItem('Central nervous system', 94, completed: 21, accuracy: 70),
  CatalogItem('Renal & genitourinary', 76, completed: 14, accuracy: 74),
];

const bloodTopics = [
  CatalogItem('Staphylococcus', 32,
      completed: 14, accuracy: 79, minutes: 18, bookmarks: 2),
  CatalogItem('Streptococcus', 28,
      completed: 10, accuracy: 70, minutes: 16, bookmarks: 1),
  CatalogItem('Malaria', 40,
      completed: 8, accuracy: 63, minutes: 24, bookmarks: 4),
  CatalogItem('Anaerobes', 18, completed: 6, accuracy: 83, minutes: 11),
  CatalogItem('Babesia', 12, completed: 0, accuracy: 0, minutes: 7),
];
