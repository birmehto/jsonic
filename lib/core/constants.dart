import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Scandi palette - muted, natural, minimal
  static const primary = Color(0xFF4A8C8C);
  static const primaryDark = Color(0xFF3A7373);
  static const accent = Color(0xFF7ABABA);
  static const error = Color(0xFFC97070);
  static const warning = Color(0xFFD4A55A);

  // JSON syntax colors (VS Code Dark+ inspired, kept readable)
  static const keyColor = Color(0xFF569CD6);
  static const stringColor = Color(0xFFCE9178);
  static const numberColor = Color(0xFFB5CEA8);
  static const booleanColor = Color(0xFF569CD6);
  static const nullColor = Color(0xFF808080);
  static const punctuationColor = Color(0xFFD4D4D4);

  // Scandi surfaces - light mode
  static const lightBackground = Color(0xFFF7F7F7);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightDivider = Color(0xFFE8E8E8);
  static const lightSubtle = Color(0xFFF0F0F0);

  // Scandi surfaces - dark mode
  static const darkBackground = Color(0xFF121218);
  static const darkSurface = Color(0xFF1A1A26);
  static const darkCard = Color(0xFF1E1E2C);
  static const darkDivider = Color(0xFF2A2A3A);
  static const darkSubtle = Color(0xFF222230);
}

class AppStrings {
  AppStrings._();

  static const appName = 'Jsonic';
  static const appTagline = 'JSON Viewer';
  static const openFile = 'Open File';
  static const fromClipboard = 'From Clipboard';
  static const fromApi = 'From API';
  static const enterJson = 'Enter JSON';
  static const history = 'History';
  static const search = 'Search';
  static const expandAll = 'Expand All';
  static const collapseAll = 'Collapse All';
  static const copyPath = 'Copy Path';
  static const copyValue = 'Copy Value';
  static const copyJson = 'Copy JSON';
  static const share = 'Share';
  static const rawJson = 'Raw JSON';
  static const format = 'Format';
  static const minify = 'Minify';
  static const favorites = 'Favorites';
  static const noHistory = 'No history yet';
  static const pasteJsonHere = 'Paste your JSON here...';
  static const enterUrl = 'Enter URL to fetch JSON from...';
  static const invalidJson = 'Invalid JSON';
  static const loading = 'Loading...';
  static const errorOccurred = 'An error occurred';
  static const nodes = 'nodes';
  static const compare = 'Compare';
  static const tools = 'Tools';
  static const fontSize = 'Font Size';
  static const theme = 'Theme';
  static const dropFiles = 'Drop JSON files here';
  static const shortcuts = 'Shortcuts';
  static const validate = 'Validate';
  static const editMode = 'Edit Mode';
  static const table = 'Table';
  static const tree = 'Tree';
  static const edit = 'Edit';
  static const delete = 'Delete';
  
}
