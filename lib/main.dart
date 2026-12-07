import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await appSettings.initPrefs();
  runApp(const AccountBookApp());
}

enum ReportKind {
  dashboard,
  goals,
  loan,
  transactions,
  statement,
  accounts,
  budget,
  categories,
  shopping,
  reminders,
  repeated,
  savings,
}

// ----------------- Models -----------------
class TransactionItem {
  final String id;
  final String type;
  String account;
  String category;
  double amount;
  String description;
  DateTime date;
  final String? linkedLoanId;

  TransactionItem({
    required this.id,
    required this.type,
    required this.account,
    required this.category,
    required this.amount,
    required this.description,
    required this.date,
    this.linkedLoanId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'account': account,
        'category': category,
        'amount': amount,
        'description': description,
        'date': date.toIso8601String(),
        'linkedLoanId': linkedLoanId,
      };

  factory TransactionItem.fromJson(Map<String, dynamic> json) => TransactionItem(
        id: json['id'].toString(),
        type: json['type'] ?? 'Expense',
        account: json['account'] ?? 'Cash in Hand',
        category: json['category'] ?? 'Others',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        description: json['description'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        linkedLoanId: json['linkedLoanId']?.toString(),
      );
}

class LoanItem {
  final String id;
  String personName;
  double amount;
  String type;
  String account;
  DateTime date;
  bool isPaid;

  LoanItem({
    required this.id,
    required this.personName,
    required this.amount,
    required this.type,
    required this.account,
    required this.date,
    this.isPaid = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'personName': personName,
        'amount': amount,
        'type': type,
        'account': account,
        'date': date.toIso8601String(),
        'isPaid': isPaid,
      };

  factory LoanItem.fromJson(Map<String, dynamic> json) => LoanItem(
        id: json['id'].toString(),
        personName: json['personName'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        type: json['type'] ?? 'Given',
        account: json['account'] ?? 'Cash in Hand',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        isPaid: json['isPaid'] ?? false,
      );
}

class ShoppingItem {
  String name;
  double amount;
  bool isChecked;

  ShoppingItem({
    required this.name,
    this.amount = 0.0,
    this.isChecked = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amount,
        'isChecked': isChecked,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        name: json['name'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        isChecked: json['isChecked'] ?? false,
      );
}

class BudgetModel {
  String category;
  double amount;

  BudgetModel({required this.category, required this.amount});

  Map<String, dynamic> toJson() => {'category': category, 'amount': amount};

  factory BudgetModel.fromJson(Map<String, dynamic> json) => BudgetModel(
        category: json['category'] ?? 'Others',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      );
}

class SavingsModel {
  String title;
  double targetAmount;
  double currentAmount;
  bool isCompleted;

  SavingsModel({
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'isCompleted': isCompleted,
      };

  factory SavingsModel.fromJson(Map<String, dynamic> json) => SavingsModel(
        title: json['title'] ?? '',
        targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 0.0,
        currentAmount: (json['currentAmount'] as num?)?.toDouble() ?? 0.0,
        isCompleted: json['isCompleted'] ?? false,
      );
}

class GoalModel {
  String title;
  double amount;
  String account;
  DateTime targetDate;
  bool hasReminder;

  GoalModel({
    required this.title,
    required this.amount,
    required this.account,
    required this.targetDate,
    this.hasReminder = false,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'amount': amount,
        'account': account,
        'targetDate': targetDate.toIso8601String(),
        'hasReminder': hasReminder,
      };

  factory GoalModel.fromJson(Map<String, dynamic> json) => GoalModel(
        title: json['title'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        account: json['account'] ?? 'Cash in Hand',
        targetDate: DateTime.tryParse(json['targetDate'] ?? '') ?? DateTime.now(),
        hasReminder: json['hasReminder'] ?? false,
      );
}

class AccountModel {
  String name;
  String type;
  String details;
  bool isDefault;

  AccountModel({
    required this.name,
    required this.type,
    required this.details,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'details': details,
        'isDefault': isDefault,
      };

  factory AccountModel.fromJson(Map<String, dynamic> json) => AccountModel(
        name: json['name'] ?? '',
        type: json['type'] ?? 'Cash',
        details: json['details'] ?? '',
        isDefault: json['isDefault'] ?? false,
      );
}

class RepeatedTransactionModel {
  String title;
  double amount;
  String frequency;

  RepeatedTransactionModel({
    required this.title,
    required this.amount,
    required this.frequency,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'amount': amount,
        'frequency': frequency,
      };

  factory RepeatedTransactionModel.fromJson(Map<String, dynamic> json) =>
      RepeatedTransactionModel(
        title: json['title'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        frequency: json['frequency'] ?? '1',
      );
}

class ReminderModel {
  String title;
  double amount;
  String dueDate;

  ReminderModel({
    required this.title,
    required this.amount,
    required this.dueDate,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'amount': amount,
        'dueDate': dueDate,
      };

  factory ReminderModel.fromJson(Map<String, dynamic> json) => ReminderModel(
        title: json['title'] ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        dueDate: json['dueDate'] ?? '1',
      );
}

// ----------------- Category Icon Registry -----------------
class CategoryIconOption {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const CategoryIconOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });
}

const List<CategoryIconOption> kCategoryIconOptions = [
  CategoryIconOption(key: 'grocery', label: 'Grocery', icon: Icons.shopping_basket, color: Color(0xFF10B981)),
  CategoryIconOption(key: 'food', label: 'Food & Rice', icon: Icons.rice_bowl, color: Color(0xFFF59E0B)),
  CategoryIconOption(key: 'snacks', label: 'Tea & Snacks', icon: Icons.local_cafe, color: Color(0xFFD97706)),
  CategoryIconOption(key: 'salary', label: 'Salary', icon: Icons.payments, color: Color(0xFF22C55E)),
  CategoryIconOption(key: 'money', label: 'Cash & Fund', icon: Icons.monetization_on, color: Color(0xFF16A34A)),
  CategoryIconOption(key: 'transport', label: 'Transport', icon: Icons.directions_car, color: Color(0xFF38BDF8)),
  CategoryIconOption(key: 'bike', label: 'Bike / Ride', icon: Icons.two_wheeler, color: Color(0xFF0EA5E9)),
  CategoryIconOption(key: 'bus', label: 'Bus / Travel', icon: Icons.directions_bus, color: Color(0xFF6366F1)),
  CategoryIconOption(key: 'home', label: 'House & Rent', icon: Icons.home, color: Color(0xFF8B5CF6)),
  CategoryIconOption(key: 'bills', label: 'Utility Bill', icon: Icons.bolt, color: Color(0xFFEAB308)),
  CategoryIconOption(key: 'health', label: 'Health', icon: Icons.medical_services, color: Color(0xFFEF4444)),
  CategoryIconOption(key: 'shopping', label: 'Shopping', icon: Icons.shopping_bag, color: Color(0xFFEC4899)),
  CategoryIconOption(key: 'education', label: 'Education', icon: Icons.school, color: Color(0xFF14B8A6)),
  CategoryIconOption(key: 'others', label: 'Others', icon: Icons.category, color: Color(0xFF94A3B8)),
];

CategoryIconOption resolveCategoryIcon(String categoryName, {String? customKey}) {
  if (customKey != null) {
    final found = kCategoryIconOptions.where((e) => e.key == customKey);
    if (found.isNotEmpty) return found.first;
  }
  final lower = categoryName.toLowerCase();
  if (lower.contains('grocery') || lower.contains('বাজার')) return kCategoryIconOptions[0];
  if (lower.contains('food') || lower.contains('rice') || lower.contains('খাবার')) return kCategoryIconOptions[1];
  if (lower.contains('tea') || lower.contains('snack') || lower.contains('চা') || lower.contains('নাস্তা')) return kCategoryIconOptions[2];
  if (lower.contains('salary') || lower.contains('বেতন')) return kCategoryIconOptions[3];
  if (lower.contains('transport') || lower.contains('যাতায়াত') || lower.contains('যাতায়াত')) return kCategoryIconOptions[5];
  if (lower.contains('home') || lower.contains('rent') || lower.contains('বাড়ি')) return kCategoryIconOptions[8];
  if (lower.contains('bill') || lower.contains('electric')) return kCategoryIconOptions[9];
  return kCategoryIconOptions.last;
}

// ----------------- State Management with Persistent Storage -----------------
class AppSettingsNotifier extends ChangeNotifier {
  late SharedPreferences _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  String _languagePreference = 'System Default';
  String currency = '৳';
  String timeFilter = 'This Month';
  String appPin = '1234';

  String profileName = 'Md. Alamgir Hossain';
  String profileEmail = 'alamgir@email.com';
  String profileGender = 'Male';
  String profileBirthDate = '01-01-1995';
  String profileMobile = '018xxxxxxxx';
  String profileImagePath = '';

  bool useFaceLock = false;
  bool useFingerprint = false;
  bool useNoneLock = true;
  bool usePatternLock = false;
  bool usePinLock = false;

  bool dailyReminder = true;
  bool budgetAlert = true;
  bool loanAlert = true;
  String notificationSound = 'Default';

  final Map<String, bool> _screenHiddenMap = {};

  bool isScreenHidden(String screenKey) => _screenHiddenMap[screenKey] ?? true;

  void toggleScreenHide(String screenKey) {
    final current = _screenHiddenMap[screenKey] ?? true;
    _screenHiddenMap[screenKey] = !current;
    notifyListeners();
  }

  void resetAllHiddenAmounts() {
    if (_screenHiddenMap.isNotEmpty) {
      _screenHiddenMap.clear();
      notifyListeners();
    }
  }

  String formatAmount(dynamic amount, String screenKey, {String prefix = '', String suffix = ''}) {
    if (isScreenHidden(screenKey)) return '$prefix******$suffix';
    return '$prefix${localizeNumber(amount)}$suffix';
  }

  int selectedMonthIndex = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  DateTime? customStartDate;
  DateTime? customEndDate;

  List<String> categories = [
    'Grocery',
    'Others',
    'Salary',
    'Tea & Snacks',
    'Transport',
  ];

  Map<String, String> categoryIconMap = {
    'Grocery': 'grocery',
    'Others': 'others',
    'Salary': 'salary',
    'Tea & Snacks': 'snacks',
    'Transport': 'transport',
  };

  List<AccountModel> accounts = [
    AccountModel(name: 'Bikash', type: 'Mobile Banking', details: '018xxxxxxxx', isDefault: false),
    AccountModel(name: 'Cash in Hand', type: 'Cash', details: 'Main pocket cash', isDefault: true),
    AccountModel(name: 'Dutch-Bangla Bank', type: 'Bank', details: 'A/C: ...1234', isDefault: false),
    AccountModel(name: 'Nagad', type: 'Mobile Banking', details: '017xxxxxxxx', isDefault: false),
    AccountModel(name: 'UCB Bank', type: 'Bank', details: 'A/C: ...4589', isDefault: false),
  ];

  String defaultCategory = 'Others';
  double monthlyBudget = 15000.0;

  List<TransactionItem> transactions = [
    TransactionItem(
      id: '1',
      type: 'Income',
      account: 'Cash in Hand',
      category: 'Salary',
      amount: 45000.0,
      description: 'Monthly Salary',
      date: DateTime.now(),
    ),
    TransactionItem(
      id: '2',
      type: 'Expense',
      account: 'Cash in Hand',
      category: 'Tea & Snacks',
      amount: 350.0,
      description: 'Evening snacks',
      date: DateTime.now(),
    ),
  ];

  List<LoanItem> loans = [
    LoanItem(
      id: '101',
      personName: 'Rofiqul Islam',
      amount: 2000.0,
      type: 'Given',
      account: 'Cash in Hand',
      date: DateTime.now(),
      isPaid: false,
    ),
  ];

  List<ShoppingItem> shoppingList = [
    ShoppingItem(name: 'Cooking Oil', amount: 150.0, isChecked: true),
    ShoppingItem(name: 'Rice (5 kg)', amount: 450.0, isChecked: false),
  ];

  List<BudgetModel> budgets = [
    BudgetModel(category: 'Food & Hotel', amount: 5000.0),
    BudgetModel(category: 'Transport', amount: 3000.0),
  ];

  List<SavingsModel> savingsList = [
    SavingsModel(title: 'Arufa Savings', targetAmount: 500000, currentAmount: 25000),
  ];

  List<GoalModel> goalsList = [
    GoalModel(
      title: 'House Construction',
      amount: 2500000,
      account: 'Dutch-Bangla Bank',
      targetDate: DateTime.now().add(const Duration(days: 365)),
      hasReminder: true,
    ),
  ];

  List<RepeatedTransactionModel> repeatedTransactions = [
    RepeatedTransactionModel(title: 'House Rent', amount: 8000, frequency: '1'),
    RepeatedTransactionModel(title: 'WiFi Bill', amount: 1000, frequency: '10'),
  ];

  List<ReminderModel> reminders = [
    ReminderModel(title: 'Electricity Bill', amount: 1200, dueDate: '15'),
  ];

  String get defaultAccountName =>
      accounts.firstWhere((acc) => acc.isDefault, orElse: () => accounts.first).name;

  String _resolveSystemLanguage() {
    final code = Platform.localeName.toLowerCase();
    if (code.startsWith('bn')) return 'Bangla';
    if (code.startsWith('ar')) return 'Arabic';
    return 'English';
  }

  String get languagePreference => _languagePreference;

  String get language {
    if (_languagePreference == 'System Default') {
      return _resolveSystemLanguage();
    }
    return _languagePreference;
  }

  Future<void> initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    appPin = _prefs.getString('appPin') ?? '1234';
    _languagePreference = _prefs.getString('languagePreference') ?? 'System Default';
    currency = _prefs.getString('currency') ?? '৳';
    monthlyBudget = _prefs.getDouble('monthlyBudget') ?? 15000.0;

    String themeStr = _prefs.getString('themeMode') ?? 'system';
    if (themeStr == 'light') {
      _themeMode = ThemeMode.light;
    } else if (themeStr == 'dark') {
      _themeMode = ThemeMode.dark;
    } else {
      _themeMode = ThemeMode.system;
    }

    profileName = _prefs.getString('profileName') ?? 'Md. Alamgir Hossain';
    profileEmail = _prefs.getString('profileEmail') ?? 'alamgir@email.com';
    profileGender = _prefs.getString('profileGender') ?? 'Male';
    profileBirthDate = _prefs.getString('profileBirthDate') ?? '01-01-1995';
    profileMobile = _prefs.getString('profileMobile') ?? '018xxxxxxxx';
    profileImagePath = _prefs.getString('profileImagePath') ?? '';

    useFaceLock = _prefs.getBool('useFaceLock') ?? false;
    useFingerprint = _prefs.getBool('useFingerprint') ?? false;
    usePinLock = _prefs.getBool('usePinLock') ?? false;
    usePatternLock = _prefs.getBool('usePatternLock') ?? false;
    useNoneLock = _prefs.getBool('useNoneLock') ??
        (!usePinLock && !usePatternLock && !useFaceLock && !useFingerprint);

    dailyReminder = _prefs.getBool('dailyReminder') ?? true;
    budgetAlert = _prefs.getBool('budgetAlert') ?? true;
    loanAlert = _prefs.getBool('loanAlert') ?? true;
    notificationSound = _prefs.getString('notificationSound') ?? 'Default';

    final savedCats = _prefs.getStringList('categories');
    if (savedCats != null && savedCats.isNotEmpty) {
      categories = savedCats;
    }

    final savedIconMap = _prefs.getString('categoryIconMap');
    if (savedIconMap != null) {
      final decodedMap = jsonDecode(savedIconMap) as Map<String, dynamic>;
      categoryIconMap = decodedMap.map((k, v) => MapEntry(k, v.toString()));
    }

    final txnJson = _prefs.getString('transactions');
    if (txnJson != null) {
      final decoded = jsonDecode(txnJson) as List<dynamic>;
      transactions = decoded.map((e) => TransactionItem.fromJson(e)).toList();
    }

    final loanJson = _prefs.getString('loans');
    if (loanJson != null) {
      final decoded = jsonDecode(loanJson) as List<dynamic>;
      loans = decoded.map((e) => LoanItem.fromJson(e)).toList();
    }

    final accJson = _prefs.getString('accounts');
    if (accJson != null) {
      final decoded = jsonDecode(accJson) as List<dynamic>;
      final loaded = decoded.map((e) => AccountModel.fromJson(e)).toList();
      if (loaded.isNotEmpty) accounts = loaded;
    }

    final budgetJson = _prefs.getString('budgets');
    if (budgetJson != null) {
      final decoded = jsonDecode(budgetJson) as List<dynamic>;
      budgets = decoded.map((e) => BudgetModel.fromJson(e)).toList();
    }

    final savingsJson = _prefs.getString('savingsList');
    if (savingsJson != null) {
      final decoded = jsonDecode(savingsJson) as List<dynamic>;
      savingsList = decoded.map((e) => SavingsModel.fromJson(e)).toList();
    }

    final goalsJson = _prefs.getString('goalsList');
    if (goalsJson != null) {
      final decoded = jsonDecode(goalsJson) as List<dynamic>;
      goalsList = decoded.map((e) => GoalModel.fromJson(e)).toList();
    }

    final shoppingJson = _prefs.getString('shoppingList');
    if (shoppingJson != null) {
      final decoded = jsonDecode(shoppingJson) as List<dynamic>;
      shoppingList = decoded.map((e) => ShoppingItem.fromJson(e)).toList();
    }

    final repeatedJson = _prefs.getString('repeatedTransactions');
    if (repeatedJson != null) {
      final decoded = jsonDecode(repeatedJson) as List<dynamic>;
      repeatedTransactions = decoded.map((e) => RepeatedTransactionModel.fromJson(e)).toList();
    }

    final reminderJson = _prefs.getString('reminders');
    if (reminderJson != null) {
      final decoded = jsonDecode(reminderJson) as List<dynamic>;
      reminders = decoded.map((e) => ReminderModel.fromJson(e)).toList();
    }

    notifyListeners();
  }

  Future<void> _saveToPrefs() async {
    await _prefs.setString('appPin', appPin);
    await _prefs.setString('languagePreference', _languagePreference);
    await _prefs.setString('language', language);
    await _prefs.setString('currency', currency);
    await _prefs.setDouble('monthlyBudget', monthlyBudget);
    await _prefs.setString(
      'themeMode',
      _themeMode == ThemeMode.light
          ? 'light'
          : (_themeMode == ThemeMode.dark ? 'dark' : 'system'),
    );
    await _prefs.setString('profileName', profileName);
    await _prefs.setString('profileEmail', profileEmail);
    await _prefs.setString('profileGender', profileGender);
    await _prefs.setString('profileBirthDate', profileBirthDate);
    await _prefs.setString('profileMobile', profileMobile);
    await _prefs.setString('profileImagePath', profileImagePath);

    await _prefs.setBool('useFaceLock', useFaceLock);
    await _prefs.setBool('useFingerprint', useFingerprint);
    await _prefs.setBool('useNoneLock', useNoneLock);
    await _prefs.setBool('usePatternLock', usePatternLock);
    await _prefs.setBool('usePinLock', usePinLock);

    await _prefs.setBool('dailyReminder', dailyReminder);
    await _prefs.setBool('budgetAlert', budgetAlert);
    await _prefs.setBool('loanAlert', loanAlert);
    await _prefs.setString('notificationSound', notificationSound);

    await _prefs.setStringList('categories', categories);
    await _prefs.setString('categoryIconMap', jsonEncode(categoryIconMap));
    await _prefs.setString('transactions', jsonEncode(transactions.map((e) => e.toJson()).toList()));
    await _prefs.setString('loans', jsonEncode(loans.map((e) => e.toJson()).toList()));
    await _prefs.setString('accounts', jsonEncode(accounts.map((e) => e.toJson()).toList()));
    await _prefs.setString('budgets', jsonEncode(budgets.map((e) => e.toJson()).toList()));
    await _prefs.setString('savingsList', jsonEncode(savingsList.map((e) => e.toJson()).toList()));
    await _prefs.setString('goalsList', jsonEncode(goalsList.map((e) => e.toJson()).toList()));
    await _prefs.setString('shoppingList', jsonEncode(shoppingList.map((e) => e.toJson()).toList()));
    await _prefs.setString('repeatedTransactions', jsonEncode(repeatedTransactions.map((e) => e.toJson()).toList()));
    await _prefs.setString('reminders', jsonEncode(reminders.map((e) => e.toJson()).toList()));
  }

  ThemeMode get themeMode => _themeMode;

  String localizeNumber(dynamic number) {
    String str = number.toString();
    if (language != 'Bangla') return str;
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    for (int i = 0; i < englishDigits.length; i++) {
      str = str.replaceAll(englishDigits[i], banglaDigits[i]);
    }
    return str;
  }

  String formatDateOnly(DateTime dt) {
    final datePart =
        '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    return localizeNumber(datePart);
  }

  String formatTimeOnly(DateTime dt) {
    int hour12 = dt.hour % 12;
    if (hour12 == 0) hour12 = 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final timePart =
        '${hour12.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $period';
    return localizeNumber(timePart);
  }

  String formatDateTimeDisplay(DateTime dt) {
    return '${formatDateOnly(dt)} ${formatTimeOnly(dt)}';
  }

  String getLocalizedMonth(int monthIndex) {
    const engMonths = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    const banMonths = [
      'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
      'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'
    ];
    const arbMonths = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];

    if (monthIndex < 1 || monthIndex > 12) return engMonths[0];
    if (language == 'Bangla') return banMonths[monthIndex - 1];
    if (language == 'Arabic') return arbMonths[monthIndex - 1];
    return engMonths[monthIndex - 1];
  }

  String getAppTitle() {
    if (language == 'Bangla') return 'হিসাবের খাতা';
    if (language == 'Arabic') return 'دفتر الحسابات';
    return 'Account Book';
  }

  String translate(String key) {
    if (language == 'Bangla') {
      switch (key) {
        case 'Account Book': return 'হিসাবের খাতা';
        case 'Account Book Report': return 'হিসাবের খাতা রিপোর্ট';
        case 'Dashboard Analytics': return 'ড্যাশবোর্ড অ্যানালিটিক্স';
        case 'Categories': return 'ক্যাটাগরি সমূহ';
        case 'Accounts': return 'অ্যাকাউন্ট সমূহ';
        case 'Theme': return 'থিম';
        case 'Language': return 'ভাষা';
        case 'System Default': return 'সিস্টেম ডিফল্ট';
        case 'About App': return 'অ্যাপ সম্পর্কে';
        case 'Current Balance': return 'বর্তমান ব্যালেন্স';
        case 'Total Balance': return 'বর্তমান ব্যালেন্স';
        case 'Net Balance': return 'বর্তমান ব্যালেন্স';
        case 'Net Loan Balance': return 'নেট লোন ব্যালেন্স';
        case 'Month': return 'মাস';
        case 'Year': return 'বছর';
        case 'Income': return 'আয়';
        case 'Expense': return 'ব্যয়';
        case 'Quick Access': return 'কুইক এক্সেস';
        case 'Recent Transactions': return 'সাম্প্রতিক লেনদেন';
        case 'Budget': return 'বাজেট';
        case 'Reminder': return 'রিমাইন্ডার';
        case 'Repeat': return 'রিপিট';
        case 'Savings': return 'সেভিংস';
        case 'Shopping': return 'শপিং';
        case 'Account': return 'হিসাব';
        case 'Loan': return 'লোন';
        case 'Transactions': return 'লেনদেন';
        case 'Report': return 'রিপোর্ট';
        case 'Profile': return 'প্রোফাইল';
        case 'Grocery': return 'মুদি বাজার';
        case 'Others': return 'অন্যান্য';
        case 'Salary': return 'বেতন';
        case 'Tea & Snacks': return 'চা ও নাস্তা';
        case 'Transport': return 'যাতায়াত';
        case 'Food & Hotel': return 'খাবার ও হোটেল';
        case 'Bikash': return 'বিকাশ';
        case 'Cash in Hand': return 'হাতে নগদ টাকা';
        case 'Dutch-Bangla Bank': return 'ডাচ-বাংলা ব্যাংক';
        case 'Nagad': return 'নগদ';
        case 'UCB Bank': return 'ইউসিবি ব্যাংক';
        case 'Mobile Banking': return 'মোবাইল ব্যাংকিং';
        case 'Cash': return 'নগদ';
        case 'Bank': return 'ব্যাংক';
        case 'Settings': return 'সেটিংস';
        case 'Goals': return 'লক্ষ্য';
        case 'Add Goal': return 'নতুন লক্ষ্য যোগ করুন';
        case 'Edit Goal': return 'লক্ষ্য সম্পাদনা করুন';
        case 'Goal Title': return 'লক্ষ্যের নাম';
        case 'Goal Amount': return 'লক্ষ্যের পরিমাণ';
        case 'Target Date': return 'টার্গেট তারিখ';
        case 'Set Reminder': return 'রিমাইন্ডার চালু করুন';
        case 'Calculators': return 'ক্যালকুলেটর হাব';
        case 'Enter Your PIN': return 'আপনার পিন লিখুন';
        case 'Unlock': return 'আনলক করুন';
        case 'Forgot PIN?': return 'পিন রিসেট / ভুলে গেছেন?';
        case 'This Month': return 'চলতি মাস';
        case 'Custom Months': return 'কাস্টম মাস';
        case 'Custom Years': return 'কাস্টম বছর';
        case 'Custom Range': return 'কাস্টম রেঞ্জ';
        case 'Financial Overview Summary': return 'আর্থিক সারসংক্ষেপ';
        case 'Total Income': return 'মোট আয়';
        case 'Total Expense': return 'মোট ব্যয়';
        case 'Loan & Debt Overview': return 'ঋণ ও দেনার বিবরণী';
        case 'Total Loan Given': return 'মোট প্রদত্ত লোন';
        case 'Total Loan Taken': return 'মোট গৃহীত লোন';
        case 'Start Date': return 'শুরুর তারিখ';
        case 'End Date': return 'শেষ তারিখ';
        case 'Loan & Debt': return 'লোন ও দেনা';
        case 'Search (note, category)...': return 'অনুসন্ধান (নোট, ক্যাটাগরি)...';
        case 'Reports & Analysis': return 'রিপোর্ট ও বিশ্লেষণ';
        case 'Monthly Budget Overview': return 'মাসিক বাজেট সারসংক্ষেপ';
        case 'Expense Categories': return 'ব্যয়ের ক্যাটাগরি';
        case 'All Transactions': return 'সকল লেনদেন';
        case 'All': return 'সকল';
        case 'Given': return 'প্রদত্ত';
        case 'Taken': return 'গৃহীত';
        case 'Paid': return 'পরিশোধিত';
        case 'Loan List': return 'লোনের তালিকা';
        case 'No loans found': return 'কোনো লোন পাওয়া যায়নি';
        case 'Sort: Low-High': return 'সর্ট: কম থেকে বেশি';
        case 'Sort: High-Low': return 'সর্ট: বেশি থেকে কম';
        case 'Profile & Settings': return 'প্রোফাইল ও সেটিংস';
        case 'Edit Profile': return 'প্রোফাইল সম্পাদনা করুন';
        case 'Privacy & Security': return 'গোপনীয়তা ও নিরাপত্তা';
        case 'Notification Settings': return 'নোটিফিকেশন সেটিংস';
        case 'Sign Out': return 'লগআউট';
        case 'Version 1.0.0': return 'সংস্করণ ১.০.০';
        case 'Security Options': return 'নিরাপত্তা অপশনসমূহ';
        case 'Face Unlock': return 'ফেস আনলক';
        case 'Scan & unlock with camera': return 'ক্যামেরা স্ক্যান করে আনলক করুন';
        case 'Fingerprint Sensor': return 'ফিঙ্গারপ্রিন্ট সেন্সর';
        case 'Unlock using device fingerprint': return 'ডিভাইস ফিঙ্গারপ্রিন্ট ব্যবহার করুন';
        case 'None (No Lock)': return 'কোনো লক নেই (ডিফল্ট ওপেন)';
        case 'Bypass lock screen security': return 'লক স্ক্রিন ছাড়াই সরাসরি অ্যাপ ওপেন হবে';
        case 'Pattern Lock': return 'প্যাটার্ন লক';
        case 'Draw a secure pattern shape': return 'নিরাপদ প্যাটার্ন আঁকুন';
        case 'PIN Code Lock': return 'পিন কোড লক';
        case 'Use a 4-digit numeric code': return '৪-সংখ্যার সংখ্যাসূচক পিন চালু করুন';
        case 'Change PIN Code': return 'পিন কোড পরিবর্তন করুন';
        case '4-Digit App PIN': return '৪-সংখ্যার অ্যাপ পিন';
        case 'Save Changes': return 'পরিবর্তন সংরক্ষণ করুন';
        case 'Manage App Alerts & Reminders': return 'অ্যাপ অ্যালার্ট ও রিমাইন্ডার ম্যানেজ করুন';
        case 'Daily Transaction Reminder': return 'দৈনিক লেনদেন রিমাইন্ডার';
        case 'Get reminded to record daily expenses': return 'প্রতিদিনের খরচ রেকর্ড করার কথা মনে করিয়ে দিন';
        case 'Budget Limit Alert': return 'বাজেট সীমা অ্যালার্ট';
        case 'Notify when expenses reach near budget limit': return 'ব্যয় বাজেট সীমার কাছাকাছি পৌঁছালে জানান';
        case 'Loan Payment Due Alert': return 'লোন পরিশোধের তারিখের অ্যালার্ট';
        case 'Alert on upcoming loan settlement dates': return 'আসন্ন লোন পরিশোধের তারিখ সম্পর্কে সতর্ক করুন';
        case 'Notification Sound & Alert Tone': return 'নোটিফিকেশন সাউন্ড ও অ্যালার্ট টোন';
        case 'Default': return 'ডিফল্ট';
        case 'App Chime': return 'অ্যাপ চইম';
        case 'Custom from Device Memory': return 'ডিভাইস মেমোরি থেকে কাস্টম';
        case 'Monthly Salary': return 'মাসিক বেতন';
        case 'Evening snacks': return 'বিকেলের নাস্তা';
        case 'Preferences': return 'পছন্দসমূহ';
        case 'Male': return 'পুরুষ';
        case 'Female': return 'মহিলা';
        case 'Other': return 'অন্যান্য';
        case 'Gender': return 'লিঙ্গ';
        case 'DOB': return 'জন্মতারিখ';
        case 'Birth Date (DD-MM-YYYY)': return 'জন্মতারিখ (দিন-মাস-বছর)';
        case 'Mobile': return 'মোবাইল';
        case 'Mobile Number': return 'মোবাইল নম্বর';
        case 'Name': return 'নাম';
        case 'Email': return 'ইমেল';
        case 'Spent': return 'ব্যয় হয়েছে';
        case 'Budget:': return 'বাজেট:';
        case 'Spent:': return 'ব্যয়:';
        case 'Total Income:': return 'মোট আয়:';
        case 'Total Expense:': return 'মোট ব্যয়:';
        case 'Cancel': return 'বাতিল';
        case 'Save': return 'সংরক্ষণ';
        case 'Add Account': return 'অ্যাকাউন্ট যোগ করুন';
        case 'Edit Account': return 'অ্যাকাউন্ট সম্পাদনা';
        case 'Account Name': return 'অ্যাকাউন্টের নাম';
        case 'Type': return 'ধরন';
        case 'Details / Account Number': return 'বিবরণ / অ্যাকাউন্ট নম্বর';
        case 'Add New Transaction': return 'নতুন লেনদেন যোগ করুন';
        case 'Edit Transaction': return 'লেনদেন সম্পাদনা';
        case 'Cash In': return 'আয় (Cash In)';
        case 'Cash Out': return 'ব্যয় (Cash Out)';
        case 'Description': return 'বিবরণ';
        case 'Amount': return 'পরিমাণ';
        case 'Person Name': return 'ব্যক্তির নাম';
        case 'Add New Loan / Debt': return 'নতুন লোন বা দেনা যোগ করুন';
        case 'Edit Loan / Debt': return 'লোন বা দেনা সম্পাদনা করুন';
        case 'Select Account': return 'অ্যাকাউন্ট সিলেক্ট করুন';
        case 'Print': return 'প্রিন্ট';
        case 'Open': return 'ওপেন';
        default: return key;
      }
    } else if (language == 'Arabic') {
      switch (key) {
        case 'Account Book': return 'دفتر الحسابات';
        case 'Account Book Report': return 'تقرير دفتر الحسابات';
        case 'Dashboard Analytics': return 'تحليلات لوحة القيادة';
        case 'Categories': return 'الفئات';
        case 'Accounts': return 'الحسابات';
        case 'Theme': return 'المظهر';
        case 'Language': return 'اللغة';
        case 'System Default': return 'افتراضي النظام';
        case 'About App': return 'حول التطبيق';
        case 'Current Balance': return 'الرصيد الحالي';
        case 'Total Balance': return 'الرصيد الحالي';
        case 'Net Balance': return 'الرصيد الحالي';
        case 'Net Loan Balance': return 'صافي رصيد القروض';
        case 'Month': return 'شهر';
        case 'Year': return 'سنة';
        case 'Income': return 'إيرادات';
        case 'Expense': return 'مصروفات';
        case 'Quick Access': return 'وصول سريع';
        case 'Recent Transactions': return 'المعاملات الأخيرة';
        case 'Budget': return 'الميزانية';
        case 'Reminder': return 'التذكيرات';
        case 'Repeat': return 'متكرر';
        case 'Savings': return 'المدخرات';
        case 'Shopping': return 'التسوق';
        case 'Account': return 'حساب';
        case 'Loan': return 'قرض';
        case 'Transactions': return 'المعاملات';
        case 'Report': return 'تقرير';
        case 'Profile': return 'الملف الشخصي';
        case 'Grocery': return 'بقالة';
        case 'Others': return 'أخرى';
        case 'Salary': return 'راتب';
        case 'Tea & Snacks': return 'شاي ووجبات خفيفة';
        case 'Transport': return 'مواصلات';
        case 'Food & Hotel': return 'طعام وفنادق';
        case 'Bikash': return 'بيكاش';
        case 'Cash in Hand': return 'نقداً في اليد';
        case 'Dutch-Bangla Bank': return 'بنك دتش بنغلا';
        case 'Nagad': return 'نقد';
        case 'UCB Bank': return 'بنك UCB';
        case 'Mobile Banking': return 'خدمات مصرفية عبر الهاتف المحمول';
        case 'Cash': return 'نقدي';
        case 'Bank': return 'بنك';
        case 'Settings': return 'الإعدادات';
        case 'Goals': return 'الأهداف';
        case 'Add Goal': return 'إضافة هدف';
        case 'Edit Goal': return 'تعديل الهدف';
        case 'Goal Title': return 'عنوان الهدف';
        case 'Goal Amount': return 'مبلغ الهدف';
        case 'Target Date': return 'التاريخ المستهدف';
        case 'Set Reminder': return 'تعيين تذكير';
        case 'Calculators': return 'الحاسبات';
        case 'Enter Your PIN': return 'أدخل رقم التعريف الشخصي';
        case 'Unlock': return 'فتح القفل';
        case 'Forgot PIN?': return 'نسيت / إعادة تعيين PIN؟';
        case 'This Month': return 'هذا الشهر';
        case 'Custom Months': return 'أشهر مخصصة';
        case 'Custom Years': return 'سنوات مخصصة';
        case 'Custom Range': return 'نطاق مخصص';
        case 'Financial Overview Summary': return 'ملخص النظرة العامة المالية';
        case 'Total Income': return 'إجمالي الدخل';
        case 'Total Expense': return 'إجمالي المصروفات';
        case 'Loan & Debt Overview': return 'نظرة عامة على القروض والديون';
        case 'Total Loan Given': return 'إجمالي القروض الممنوحة';
        case 'Total Loan Taken': return 'إجمالي القروض المستلمة';
        case 'Start Date': return 'تاريخ البدء';
        case 'End Date': return 'تاريخ الانتهاء';
        case 'Loan & Debt': return 'القروض والديون';
        case 'Search (note, category)...': return 'بحث (ملاحظة، فئة)...';
        case 'Reports & Analysis': return 'التقارير والتحليلات';
        case 'Monthly Budget Overview': return 'نظرة عامة على الميزانية الشهرية';
        case 'Expense Categories': return 'فئات المصروفات';
        case 'All Transactions': return 'جميع المعاملات';
        case 'All': return 'الكل';
        case 'Given': return 'ممنوح';
        case 'Taken': return 'مستلم';
        case 'Paid': return 'مدفوع';
        case 'Loan List': return 'قائمة القروض';
        case 'No loans found': return 'لم يتم العثور على قروض';
        case 'Sort: Low-High': return 'ترتيب: من الأقل إلى الأعلى';
        case 'Sort: High-Low': return 'ترتيب: من الأعلى إلى الأقل';
        case 'Profile & Settings': return 'الملف الشخصي والإعدادات';
        case 'Edit Profile': return 'تعديل الملف الشخصي';
        case 'Privacy & Security': return 'الخصوصية والأمان';
        case 'Notification Settings': return 'إعدادات الإشعارات';
        case 'Sign Out': return 'تسجيل الخروج';
        case 'Version 1.0.0': return 'الإصدار 1.0.0';
        case 'Security Options': return 'خيارات الأمان';
        case 'Face Unlock': return 'فتح القفل بالوجه';
        case 'Scan & unlock with camera': return 'الفتح بالكاميرا';
        case 'Fingerprint Sensor': return 'مستشعر بصمة الإصبع';
        case 'Unlock using device fingerprint': return 'فتح القفل باستخدام بصمة الجهاز';
        case 'None (No Lock)': return 'بلا (بدون قفل)';
        case 'Bypass lock screen security': return 'تجاوز أمان شاشة القفل';
        case 'Pattern Lock': return 'قفل النمط';
        case 'Draw a secure pattern shape': return 'رسم نمط آمن';
        case 'PIN Code Lock': return 'قفل رمز PIN';
        case 'Use a 4-digit numeric code': return 'استخدام رمز مكون من 4 أرقام';
        case 'Change PIN Code': return 'تغيير رمز PIN';
        case '4-Digit App PIN': return 'رمز PIN للتطبيق مكون من 4 أرقام';
        case 'Save Changes': return 'حفظ التغييرات';
        case 'Manage App Alerts & Reminders': return 'إدارة تنبيهات وتذكيرات التطبيق';
        case 'Daily Transaction Reminder': return 'تذكير المعاملات اليومية';
        case 'Get reminded to record daily expenses': return 'التذكير بتسجيل المصروفات اليومية';
        case 'Budget Limit Alert': return 'تنبيه حد الميزانية';
        case 'Notify when expenses reach near budget limit': return 'التنبيه عند وصول المصروفات إلى حد الميزانية';
        case 'Loan Payment Due Alert': return 'تنبيه استحقاق سداد القرض';
        case 'Alert on upcoming loan settlement dates': return 'التنبيه بمواعيد تسوية القروض القادمة';
        case 'Notification Sound & Alert Tone': return 'صوت الإشعار ونغمة التنبيه';
        case 'Default': return 'افتراضي';
        case 'App Chime': return 'رنين التطبيق';
        case 'Custom from Device Memory': return 'مخصص من ذاكرة الجهاز';
        case 'Monthly Salary': return 'راتب شهري';
        case 'Evening snacks': return 'وجبة خفيفة المساء';
        case 'Preferences': return 'التفضيلات';
        case 'Male': return 'ذكر';
        case 'Female': return 'أنثى';
        case 'Other': return 'آخر';
        case 'Gender': return 'الجنس';
        case 'DOB': return 'تاريخ الميلاد';
        case 'Birth Date (DD-MM-YYYY)': return 'تاريخ الميلاد (يوم-شهر-سنة)';
        case 'Mobile': return 'محمول';
        case 'Mobile Number': return 'رقم الهاتف المحمول';
        case 'Name': return 'الاسم';
        case 'Email': return 'البريد الإلكتروني';
        case 'Spent': return 'المصروف';
        case 'Budget:': return 'الميزانية:';
        case 'Spent:': return 'المصروف:';
        case 'Total Income:': return 'إجمالي الدخل:';
        case 'Total Expense:': return 'إجمالي المصروفات:';
        case 'Cancel': return 'إلغاء';
        case 'Save': return 'حفظ';
        case 'Add Account': return 'إضافة حساب';
        case 'Edit Account': return 'تعديل الحساب';
        case 'Account Name': return 'اسم الحساب';
        case 'Type': return 'النوع';
        case 'Details / Account Number': return 'التفاصيل / رقم الحساب';
        case 'Add New Transaction': return 'إضافة معاملة جديدة';
        case 'Edit Transaction': return 'تعديل المعاملة';
        case 'Cash In': return 'إيداع';
        case 'Cash Out': return 'سحب';
        case 'Description': return 'الوصف';
        case 'Amount': return 'المبلغ';
        case 'Person Name': return 'اسم الشخص';
        case 'Add New Loan / Debt': return 'إضافة قرض / دين جديد';
        case 'Edit Loan / Debt': return 'تعديل القرض / الدين';
        case 'Select Account': return 'اختر الحساب';
        case 'Print': return 'طباعة';
        case 'Open': return 'فتح';
        default: return key;
      }
    }
    if (key == 'Total Balance' || key == 'Net Balance') return 'Current Balance';
    return key;
  }

  void setTheme(ThemeMode mode) {
    _themeMode = mode;
    _saveToPrefs();
    notifyListeners();
  }

  void setLanguage(String langPref) {
    _languagePreference = langPref;
    _saveToPrefs();
    notifyListeners();
  }

  void setTimeFilter(String filter) {
    timeFilter = filter;
    notifyListeners();
  }

  void setMonthYear(int month, int year) {
    selectedMonthIndex = month;
    selectedYear = year;
    notifyListeners();
  }

  void setCustomDateRange(DateTime? start, DateTime? end) {
    customStartDate = start;
    customEndDate = end;
    notifyListeners();
  }

  void setCurrency(String newCurrency) {
    currency = newCurrency;
    _saveToPrefs();
    notifyListeners();
  }

  void updatePin(String newPin) {
    appPin = newPin;
    _saveToPrefs();
    notifyListeners();
  }

  void updateProfile({
    required String name,
    required String email,
    required String gender,
    required String birthDate,
    required String mobile,
    String? imagePath,
  }) {
    profileName = name;
    profileEmail = email;
    profileGender = gender;
    profileBirthDate = birthDate;
    profileMobile = mobile;
    if (imagePath != null) profileImagePath = imagePath;
    _saveToPrefs();
    notifyListeners();
  }

  void updateSecurityToggles({
    required bool face,
    required bool fingerprint,
    required bool none,
    required bool pattern,
    required bool pin,
  }) {
    useFaceLock = face;
    useFingerprint = fingerprint;
    useNoneLock = none;
    usePatternLock = pattern;
    usePinLock = pin;
    _saveToPrefs();
    notifyListeners();
  }

  void toggleNotification(String key, bool val) {
    if (key == 'daily') dailyReminder = val;
    if (key == 'budget') budgetAlert = val;
    if (key == 'loan') loanAlert = val;
    _saveToPrefs();
    notifyListeners();
  }

  void setNotificationSound(String sound) {
    notificationSound = sound;
    _saveToPrefs();
    notifyListeners();
  }

  void addTransaction(TransactionItem txn) {
    transactions.insert(0, txn);
    _saveToPrefs();
    notifyListeners();
  }

  void updateTransactionById(String id, TransactionItem updatedTxn) {
    final idx = transactions.indexWhere((t) => t.id == id);
    if (idx != -1) {
      transactions[idx] = updatedTxn;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeTransactionById(String id) {
    transactions.removeWhere((t) => t.id == id);
    _saveToPrefs();
    notifyListeners();
  }

  double getAccountBalance(String accountName) {
    double balance = 0;
    for (var txn in transactions) {
      if (txn.account == accountName) {
        if (txn.type == 'Income') {
          balance += txn.amount;
        } else if (txn.type == 'Expense') {
          balance -= txn.amount;
        }
      }
    }
    return balance;
  }

  void addLoanWithAccount(LoanItem loan) {
    loans.insert(0, loan);
    final txnType = loan.type == 'Given' ? 'Expense' : 'Income';
    final labelType = loan.type == 'Given' ? 'Loan Given' : 'Loan Taken';
    transactions.insert(
      0,
      TransactionItem(
        id: 'loan_txn_${loan.id}',
        type: txnType,
        account: loan.account,
        category: 'Others',
        amount: loan.amount,
        description: '$labelType: ${loan.personName}',
        date: loan.date,
        linkedLoanId: loan.id,
      ),
    );
    _saveToPrefs();
    notifyListeners();
  }

  void updateLoanWithAccount(String id, String personName, double amount, String type, String account) {
    final idx = loans.indexWhere((l) => l.id == id);
    if (idx != -1) {
      final oldDate = loans[idx].date;
      loans[idx].personName = personName;
      loans[idx].amount = amount;
      loans[idx].type = type;
      loans[idx].account = account;

      final txnIdx = transactions.indexWhere((t) => t.linkedLoanId == id);
      final txnType = type == 'Given' ? 'Expense' : 'Income';
      final labelType = type == 'Given' ? 'Loan Given' : 'Loan Taken';
      final updatedTxn = TransactionItem(
        id: txnIdx != -1 ? transactions[txnIdx].id : 'loan_txn_$id',
        type: txnType,
        account: account,
        category: 'Others',
        amount: amount,
        description: '$labelType: $personName',
        date: txnIdx != -1 ? transactions[txnIdx].date : oldDate,
        linkedLoanId: id,
      );
      if (txnIdx != -1) {
        transactions[txnIdx] = updatedTxn;
      } else {
        transactions.insert(0, updatedTxn);
      }

      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeLoanById(String id) {
    loans.removeWhere((l) => l.id == id);
    transactions.removeWhere((t) => t.linkedLoanId == id);
    _saveToPrefs();
    notifyListeners();
  }

  void toggleLoanStatus(String id) {
    for (var loan in loans) {
      if (loan.id == id) {
        loan.isPaid = !loan.isPaid;
        _saveToPrefs();
        notifyListeners();
        break;
      }
    }
  }

  void sortLoans(String criteria) {
    if (criteria.contains('New-Old')) {
      loans.sort((a, b) => b.date.compareTo(a.date));
    } else if (criteria.contains('Old-New')) {
      loans.sort((a, b) => a.date.compareTo(b.date));
    } else if (criteria.contains('A-Z')) {
      loans.sort((a, b) => a.personName.toLowerCase().compareTo(b.personName.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      loans.sort((a, b) => b.personName.toLowerCase().compareTo(a.personName.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      loans.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      loans.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortTransactions(String criteria) {
    if (criteria.contains('New-Old')) {
      transactions.sort((a, b) => b.date.compareTo(a.date));
    } else if (criteria.contains('Old-New')) {
      transactions.sort((a, b) => a.date.compareTo(b.date));
    } else if (criteria.contains('A-Z')) {
      transactions.sort((a, b) => a.category.toLowerCase().compareTo(b.category.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      transactions.sort((a, b) => b.category.toLowerCase().compareTo(a.category.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      transactions.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      transactions.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortAccounts(String criteria) {
    if (criteria.contains('A-Z')) {
      accounts.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      accounts.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      accounts.sort((a, b) => getAccountBalance(b.name).compareTo(getAccountBalance(a.name)));
    } else if (criteria.contains('Small-Large')) {
      accounts.sort((a, b) => getAccountBalance(a.name).compareTo(getAccountBalance(b.name)));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortBudgets(String criteria) {
    if (criteria.contains('A-Z')) {
      budgets.sort((a, b) => a.category.toLowerCase().compareTo(b.category.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      budgets.sort((a, b) => b.category.toLowerCase().compareTo(a.category.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      budgets.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      budgets.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortCategories(String criteria) {
    if (criteria.contains('A-Z')) {
      categories.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      categories.sort((a, b) => b.toLowerCase().compareTo(a.toLowerCase()));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortShopping(String criteria) {
    if (criteria.contains('A-Z')) {
      shoppingList.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      shoppingList.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      shoppingList.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      shoppingList.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortReminders(String criteria) {
    if (criteria.contains('A-Z')) {
      reminders.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      reminders.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      reminders.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      reminders.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortRepeated(String criteria) {
    if (criteria.contains('A-Z')) {
      repeatedTransactions.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      repeatedTransactions.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      repeatedTransactions.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      repeatedTransactions.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortSavings(String criteria) {
    if (criteria.contains('A-Z')) {
      savingsList.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      savingsList.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      savingsList.sort((a, b) => b.targetAmount.compareTo(a.targetAmount));
    } else if (criteria.contains('Small-Large')) {
      savingsList.sort((a, b) => a.targetAmount.compareTo(b.targetAmount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  void sortGoals(String criteria) {
    if (criteria.contains('New-Old')) {
      goalsList.sort((a, b) => b.targetDate.compareTo(a.targetDate));
    } else if (criteria.contains('Old-New')) {
      goalsList.sort((a, b) => a.targetDate.compareTo(b.targetDate));
    } else if (criteria.contains('A-Z')) {
      goalsList.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else if (criteria.contains('Z-A')) {
      goalsList.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
    } else if (criteria.contains('Large-Small')) {
      goalsList.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (criteria.contains('Small-Large')) {
      goalsList.sort((a, b) => a.amount.compareTo(b.amount));
    }
    _saveToPrefs();
    notifyListeners();
  }

  List<TransactionItem> getFilteredTransactions() {
    return transactions.where((txn) {
      if (timeFilter == 'Custom Range' && customStartDate != null && customEndDate != null) {
        return txn.date.isAfter(customStartDate!.subtract(const Duration(days: 1))) &&
            txn.date.isBefore(customEndDate!.add(const Duration(days: 1)));
      } else if (timeFilter == 'Custom Years') {
        return txn.date.year == selectedYear;
      } else if (timeFilter == 'Custom Months') {
        return txn.date.year == selectedYear && txn.date.month == selectedMonthIndex;
      } else {
        return txn.date.year == DateTime.now().year && txn.date.month == DateTime.now().month;
      }
    }).toList();
  }

  double getTotalIncome() {
    double total = 0;
    for (var txn in getFilteredTransactions()) {
      if (txn.type == 'Income') total += txn.amount;
    }
    return total;
  }

  double getTotalExpense() {
    double total = 0;
    for (var txn in getFilteredTransactions()) {
      if (txn.type == 'Expense') total += txn.amount;
    }
    return total;
  }

  double getCurrentBalance() {
    double total = 0;
    for (var txn in transactions) {
      if (txn.type == 'Income') total += txn.amount;
      if (txn.type == 'Expense') total -= txn.amount;
    }
    return total;
  }

  double getTotalGiven() {
    double total = 0;
    for (var loan in loans) {
      if (loan.type == 'Given' && !loan.isPaid) total += loan.amount;
    }
    return total;
  }

  double getTotalTaken() {
    double total = 0;
    for (var loan in loans) {
      if (loan.type == 'Taken' && !loan.isPaid) total += loan.amount;
    }
    return total;
  }

  double getLoanCurrentBalance() => getTotalGiven() - getTotalTaken();

  void addAccount(String name, String type, String details) {
    if (name.isNotEmpty) {
      accounts.add(AccountModel(
        name: name,
        type: type,
        details: details.isEmpty ? (type == 'Cash' ? 'Hand Cash' : 'N/A') : details,
        isDefault: accounts.isEmpty,
      ));
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateAccount(int index, String name, String type, String details) {
    final oldName = accounts[index].name;
    accounts[index].name = name;
    accounts[index].type = type;
    accounts[index].details = details;
    for (var txn in transactions) {
      if (txn.account == oldName) {
        txn.account = name;
      }
    }
    for (var loan in loans) {
      if (loan.account == oldName) {
        loan.account = name;
      }
    }
    for (var goal in goalsList) {
      if (goal.account == oldName) {
        goal.account = name;
      }
    }
    _saveToPrefs();
    notifyListeners();
  }

  void setDefaultAccount(int index) {
    for (int i = 0; i < accounts.length; i++) {
      accounts[i].isDefault = (i == index);
    }
    _saveToPrefs();
    notifyListeners();
  }

  bool removeAccount(int index) {
    if (accounts.length > 1) {
      bool wasDefault = accounts[index].isDefault;
      String deletedAccName = accounts[index].name;
      accounts.removeAt(index);
      if (wasDefault) {
        accounts[0].isDefault = true;
      }
      String defaultAccName = defaultAccountName;
      for (var txn in transactions) {
        if (txn.account == deletedAccName) {
          txn.account = defaultAccName;
        }
      }
      for (var loan in loans) {
        if (loan.account == deletedAccName) {
          loan.account = defaultAccName;
        }
      }
      for (var goal in goalsList) {
        if (goal.account == deletedAccName) {
          goal.account = defaultAccName;
        }
      }
      _saveToPrefs();
      notifyListeners();
      return true;
    }
    return false;
  }

  void addBudget(String category, double amount) {
    budgets.add(BudgetModel(category: category, amount: amount));
    _saveToPrefs();
    notifyListeners();
  }

  void updateBudget(int index, String category, double amount) {
    budgets[index] = BudgetModel(category: category, amount: amount);
    _saveToPrefs();
    notifyListeners();
  }

  void removeBudget(int index) {
    budgets.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }

  void addSavings(String title, double target) {
    savingsList.add(SavingsModel(title: title, targetAmount: target, currentAmount: 0));
    _saveToPrefs();
    notifyListeners();
  }

  void updateSavings(int index, String title, double targetAmount) {
    savingsList[index].title = title;
    savingsList[index].targetAmount = targetAmount;
    _saveToPrefs();
    notifyListeners();
  }

  void removeSavings(int index) {
    savingsList.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }

  void addGoal({
    required String title,
    required double amount,
    required String account,
    required DateTime targetDate,
    required bool hasReminder,
  }) {
    goalsList.insert(
      0,
      GoalModel(
        title: title,
        amount: amount,
        account: account,
        targetDate: targetDate,
        hasReminder: hasReminder,
      ),
    );
    if (hasReminder) {
      reminders.insert(
        0,
        ReminderModel(
          title: 'Goal: $title',
          amount: amount,
          dueDate: targetDate.day.toString(),
        ),
      );
    }
    _saveToPrefs();
    notifyListeners();
  }

  void updateGoal(
    int index, {
    required String title,
    required double amount,
    required String account,
    required DateTime targetDate,
    required bool hasReminder,
  }) {
    goalsList[index] = GoalModel(
      title: title,
      amount: amount,
      account: account,
      targetDate: targetDate,
      hasReminder: hasReminder,
    );
    _saveToPrefs();
    notifyListeners();
  }

  void removeGoal(int index) {
    goalsList.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }

  void addCategory(String cat, {String iconKey = 'others'}) {
    if (cat.isNotEmpty && !categories.contains(cat)) {
      categories.add(cat);
      categoryIconMap[cat] = iconKey;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateCategory(int index, String newCat, {String? iconKey}) {
    if (newCat.isNotEmpty) {
      final oldCat = categories[index];
      final resolvedKey = iconKey ?? categoryIconMap[oldCat] ?? resolveCategoryIcon(newCat).key;
      categories[index] = newCat;
      categoryIconMap.remove(oldCat);
      categoryIconMap[newCat] = resolvedKey;
      for (var txn in transactions) {
        if (txn.category == oldCat) {
          txn.category = newCat;
        }
      }
      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeCategory(int index) {
    if (categories.length > 1) {
      final removed = categories.removeAt(index);
      categoryIconMap.remove(removed);
      _saveToPrefs();
      notifyListeners();
    }
  }

  void addRepeatedTransaction(String title, double amount, String frequency) {
    if (title.isNotEmpty) {
      repeatedTransactions.add(RepeatedTransactionModel(title: title, amount: amount, frequency: frequency));
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateRepeatedTransaction(int index, String title, double amount, String frequency) {
    repeatedTransactions[index] = RepeatedTransactionModel(title: title, amount: amount, frequency: frequency);
    _saveToPrefs();
    notifyListeners();
  }

  void removeRepeatedTransaction(int index) {
    repeatedTransactions.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }

  void addShoppingItem(String name, double amount) {
    if (name.isNotEmpty) {
      shoppingList.add(ShoppingItem(name: name, amount: amount));
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateShoppingItem(int index, String name, double amount) {
    if (name.isNotEmpty) {
      shoppingList[index].name = name;
      shoppingList[index].amount = amount;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeShoppingItem(int index) {
    shoppingList.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }

  void toggleShoppingCheck(int index) {
    shoppingList[index].isChecked = !shoppingList[index].isChecked;
    if (shoppingList[index].isChecked && shoppingList[index].amount > 0) {
      transactions.insert(
        0,
        TransactionItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: 'Expense',
          account: defaultAccountName,
          category: categories.contains('Grocery') ? 'Grocery' : categories.first,
          amount: shoppingList[index].amount,
          description: 'Shopping: ${shoppingList[index].name}',
          date: DateTime.now(),
        ),
      );
    }
    _saveToPrefs();
    notifyListeners();
  }

  void addReminder(String title, double amount, String dueDate) {
    if (title.isNotEmpty) {
      reminders.add(ReminderModel(title: title, amount: amount, dueDate: dueDate));
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateReminder(int index, String title, double amount, String dueDate) {
    reminders[index] = ReminderModel(title: title, amount: amount, dueDate: dueDate);
    _saveToPrefs();
    notifyListeners();
  }

  void removeReminder(int index) {
    reminders.removeAt(index);
    _saveToPrefs();
    notifyListeners();
  }
}

final appSettings = AppSettingsNotifier();

// ----------------- App Entry Point -----------------
class AccountBookApp extends StatelessWidget {
  const AccountBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final bool shouldShowLock =
            appSettings.usePinLock && !appSettings.useNoneLock;

        return MaterialApp(
          title: appSettings.getAppTitle(),
          debugShowCheckedModeBanner: false,
          themeMode: appSettings.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF3F4F6),
            primaryColor: const Color(0xFF38BDF8),
            cardColor: Colors.white,
            appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Colors.black),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0F172A),
            primaryColor: const Color(0xFF10B981),
            cardColor: const Color(0xFF1E293B),
            appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF1E293B), foregroundColor: Colors.white),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white),
            ),
          ),
          home: shouldShowLock ? const PinLockScreen() : const MainHomeScreen(),
        );
      },
    );
  }
}

// ----------------- Report / Statement & Export Helper -----------------
class ReportExportHelper {
  static String buildReportText(
    ReportKind kind, {
    String? customTitle,
    List<String>? headers,
    List<List<String>>? rows,
  }) {
    final StringBuffer sb = StringBuffer();
    final now = DateTime.now();
    final title = customTitle ?? _defaultTitle(kind);
    final isBangla = appSettings.language == 'Bangla';

    sb.writeln('====================================');
    sb.writeln(title);
    sb.writeln('${isBangla ? 'তৈরির সময়' : 'Generated'}: ${appSettings.formatDateTimeDisplay(now)}');
    sb.writeln('${isBangla ? 'ব্যবহারকারী' : 'User'}: ${appSettings.profileName}');
    sb.writeln('====================================');
    sb.writeln('');

    if (headers != null && rows != null) {
      sb.writeln(headers.join(' | '));
      sb.writeln('-' * 36);
      for (final r in rows) {
        sb.writeln(r.join(' | '));
      }
      sb.writeln('');
    }

    switch (kind) {
      case ReportKind.dashboard:
        sb.writeln('${appSettings.translate('Current Balance')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getCurrentBalance())}');
        sb.writeln('${appSettings.translate('Total Income')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getTotalIncome())}');
        sb.writeln('${appSettings.translate('Total Expense')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getTotalExpense())}');
        sb.writeln('${appSettings.translate('Net Loan Balance')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getLoanCurrentBalance())}');
        break;
      case ReportKind.goals:
        for (final g in appSettings.goalsList) {
          final accBal = appSettings.getAccountBalance(g.account);
          sb.writeln('• ${g.title} | ${appSettings.currency}${appSettings.localizeNumber(g.amount)} | ${appSettings.translate(g.account)} (${appSettings.currency}${appSettings.localizeNumber(accBal)}) | ${appSettings.formatDateOnly(g.targetDate)}');
        }
        break;
      case ReportKind.loan:
        sb.writeln('${appSettings.translate('Total Loan Given')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getTotalGiven())}');
        sb.writeln('${appSettings.translate('Total Loan Taken')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getTotalTaken())}');
        sb.writeln('${appSettings.translate('Net Loan Balance')}: ${appSettings.currency}${appSettings.localizeNumber(appSettings.getLoanCurrentBalance())}');
        sb.writeln('');
        for (final l in appSettings.loans) {
          sb.writeln('• ${l.personName} [${appSettings.translate(l.type)}] - ${appSettings.currency}${appSettings.localizeNumber(l.amount)} (${appSettings.translate(l.account)}) - ${l.isPaid ? appSettings.translate('Paid') : 'Active'}');
        }
        break;
      case ReportKind.transactions:
      case ReportKind.statement:
        for (final t in appSettings.transactions) {
          sb.writeln('• [${appSettings.translate(t.type)}] ${appSettings.translate(t.category)} (${appSettings.translate(t.account)}) - ${appSettings.currency}${appSettings.localizeNumber(t.amount)} | ${t.description} | ${appSettings.formatDateTimeDisplay(t.date)}');
        }
        break;
      case ReportKind.accounts:
        for (final a in appSettings.accounts) {
          sb.writeln('• ${appSettings.translate(a.name)} (${appSettings.translate(a.type)}) - ${appSettings.currency}${appSettings.localizeNumber(appSettings.getAccountBalance(a.name))} | ${a.details}');
        }
        break;
      case ReportKind.budget:
        for (final b in appSettings.budgets) {
          double spent = 0;
          for (final t in appSettings.transactions) {
            if (t.type == 'Expense' && t.category == b.category) spent += t.amount;
          }
          sb.writeln('• ${appSettings.translate(b.category)}: ${appSettings.translate('Budget:')} ${appSettings.currency}${appSettings.localizeNumber(b.amount)} | ${appSettings.translate('Spent:')} ${appSettings.currency}${appSettings.localizeNumber(spent)}');
        }
        break;
      case ReportKind.categories:
        for (final c in appSettings.categories) {
          sb.writeln('• ${appSettings.translate(c)}');
        }
        break;
      case ReportKind.shopping:
        for (final s in appSettings.shoppingList) {
          sb.writeln('• [${s.isChecked ? '✓' : ' '}] ${s.name} - ${appSettings.currency}${appSettings.localizeNumber(s.amount)}');
        }
        break;
      case ReportKind.reminders:
        for (final r in appSettings.reminders) {
          sb.writeln('• ${r.title} - ${appSettings.currency}${appSettings.localizeNumber(r.amount)} (Day: ${appSettings.localizeNumber(r.dueDate)})');
        }
        break;
      case ReportKind.repeated:
        for (final rp in appSettings.repeatedTransactions) {
          sb.writeln('• ${rp.title} - ${appSettings.currency}${appSettings.localizeNumber(rp.amount)} (Day: ${appSettings.localizeNumber(rp.frequency)})');
        }
        break;
      case ReportKind.savings:
        for (final sv in appSettings.savingsList) {
          sb.writeln('• ${sv.title}: ${appSettings.currency}${appSettings.localizeNumber(sv.currentAmount)} / ${appSettings.currency}${appSettings.localizeNumber(sv.targetAmount)}');
        }
        break;
    }

    return sb.toString();
  }

  static String _defaultTitle(ReportKind kind) {
    switch (kind) {
      case ReportKind.dashboard: return appSettings.translate('Dashboard Analytics');
      case ReportKind.goals: return appSettings.translate('Goals');
      case ReportKind.loan: return appSettings.translate('Loan & Debt');
      case ReportKind.transactions: return appSettings.translate('All Transactions');
      case ReportKind.statement: return appSettings.translate('Account Book Report');
      case ReportKind.accounts: return appSettings.translate('Accounts');
      case ReportKind.budget: return appSettings.translate('Budget');
      case ReportKind.categories: return appSettings.translate('Categories');
      case ReportKind.shopping: return appSettings.translate('Shopping');
      case ReportKind.reminders: return appSettings.translate('Reminder');
      case ReportKind.repeated: return appSettings.translate('Repeat');
      case ReportKind.savings: return appSettings.translate('Savings');
    }
  }

  static Future<void> openReportView(
    BuildContext context,
    ReportKind kind, {
    String? customTitle,
    List<String>? headers,
    List<List<String>>? rows,
  }) async {
    final text = buildReportText(kind, customTitle: customTitle, headers: headers, rows: rows);
    final title = customTitle ?? _defaultTitle(kind);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.description, color: Color(0xFF10B981)),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.45),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(
                    content: Text(appSettings.language == 'Bangla'
                        ? 'রিপোর্ট কপি হয়েছে'
                        : 'Report copied to clipboard'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 18),
            label: Text(appSettings.language == 'Bangla' ? 'কপি' : 'Copy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(appSettings.translate('Save').contains('সংরক্ষণ') ? 'ঠিক আছে' : 'OK'),
          ),
        ],
      ),
    );
  }

  static Future<void> printReport(
    BuildContext context,
    ReportKind kind, {
    String? customTitle,
    List<String>? headers,
    List<List<String>>? rows,
  }) async {
    final text = buildReportText(kind, customTitle: customTitle, headers: headers, rows: rows);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    await openReportView(context, kind, customTitle: customTitle, headers: headers, rows: rows);
  }

  static Future<void> exportToFile(
    BuildContext context,
    ReportKind kind,
    String ext, {
    String? customTitle,
    List<String>? headers,
    List<List<String>>? rows,
  }) async {
    final text = buildReportText(kind, customTitle: customTitle, headers: headers, rows: rows);
    final isBangla = appSettings.language == 'Bangla';
    try {
      final fileName = 'account_book_${kind.name}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final file = File('${Directory.systemTemp.path}/$fileName');
      await file.writeAsString(text, flush: true);
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBangla
              ? '$ext ফাইল তৈরি হয়েছে (${file.path}) এবং কপি করা হয়েছে'
              : 'Exported $ext (${file.path}) & copied to clipboard'),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isBangla
              ? 'রিপোর্ট কপি করা হয়েছে (ফাইল: $ext)'
              : 'Report copied to clipboard ($ext)'),
        ),
      );
    }
  }
}

class ReportActionBar extends StatelessWidget {
  final ReportKind kind;
  final String? customTitle;
  final List<String>? headers;
  final List<List<String>>? rows;

  const ReportActionBar({
    super.key,
    required this.kind,
    this.customTitle,
    this.headers,
    this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final isBangla = appSettings.language == 'Bangla';
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _actionChip(
            context,
            icon: Icons.folder_open,
            label: appSettings.translate('Open'),
            color: const Color(0xFF0284C7),
            onTap: () => ReportExportHelper.openReportView(
              context, kind, customTitle: customTitle, headers: headers, rows: rows,
            ),
          ),
          const SizedBox(width: 6),
          _actionChip(
            context,
            icon: Icons.print,
            label: appSettings.translate('Print'),
            color: const Color(0xFF059669),
            onTap: () => ReportExportHelper.printReport(
              context, kind, customTitle: customTitle, headers: headers, rows: rows,
            ),
          ),
          const SizedBox(width: 6),
          _actionChip(
            context,
            icon: Icons.picture_as_pdf,
            label: 'PDF',
            color: const Color(0xFFDC2626),
            onTap: () => ReportExportHelper.exportToFile(
              context, kind, 'pdf', customTitle: customTitle, headers: headers, rows: rows,
            ),
          ),
          const SizedBox(width: 6),
          _actionChip(
            context,
            icon: Icons.table_chart,
            label: isBangla ? 'এক্সেল' : 'Excel',
            color: const Color(0xFF16A34A),
            onTap: () => ReportExportHelper.exportToFile(
              context, kind, 'csv', customTitle: customTitle, headers: headers, rows: rows,
            ),
          ),
          const SizedBox(width: 6),
          _actionChip(
            context,
            icon: Icons.description,
            label: isBangla ? 'ওয়ার্ড' : 'Word',
            color: const Color(0xFF2563EB),
            onTap: () => ReportExportHelper.exportToFile(
              context, kind, 'doc', customTitle: customTitle, headers: headers, rows: rows,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- PIN Lock Screen -----------------
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _enteredPin = '';
  String _errorMessage = '';

  void _onKeyPress(String val) {
    if (_enteredPin.length < 4) {
      setState(() {
        _enteredPin += val;
        _errorMessage = '';
      });
      if (_enteredPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = '';
      });
    }
  }

  void _verifyPin() {
    if (_enteredPin == appSettings.appPin) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainHomeScreen()),
      );
    } else {
      setState(() {
        _errorMessage = appSettings.language == 'Bangla'
            ? 'ভুল পিন! আবার চেষ্টা করুন।'
            : (appSettings.language == 'Arabic' ? 'رمز PIN غير صحيح! حاول مرة أخرى.' : 'Incorrect PIN! Try again.');
        _enteredPin = '';
      });
    }
  }

  void _showForgotPinDialog() {
    final TextEditingController emailCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appSettings.language == 'Bangla' ? 'পিন রিসেট করুন' : 'Reset PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(appSettings.language == 'Bangla'
                ? 'আপনার রেজিস্টার্ড ইমেল (${appSettings.profileEmail}) লিখুন:'
                : 'Enter your registered email (${appSettings.profileEmail}):'),
            const SizedBox(height: 10),
            TextField(
              controller: emailCtrl,
              decoration: InputDecoration(
                labelText: appSettings.translate('Email'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(appSettings.translate('Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              if (emailCtrl.text.trim() == appSettings.profileEmail) {
                appSettings.updatePin('1234');
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(appSettings.language == 'Bangla'
                        ? 'পিন রিসেট হয়ে ১২৩৪ হয়েছে!'
                        : 'PIN reset to 1234!'),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(appSettings.language == 'Bangla'
                        ? 'ইমেল মেলেনি!'
                        : 'Email does not match!'),
                  ),
                );
              }
            },
            child: Text(appSettings.language == 'Bangla' ? 'রিসেট' : 'Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 54, color: Color(0xFF10B981)),
            const SizedBox(height: 14),
            Text(
              appSettings.translate('Enter Your PIN'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${appSettings.language == 'Bangla' ? 'ডিফল্ট পিন' : 'Default PIN'}: ${appSettings.localizeNumber(appSettings.appPin)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                bool filled = index < _enteredPin.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? const Color(0xFF10B981) : Colors.transparent,
                    border: Border.all(color: const Color(0xFF10B981), width: 2),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            if (_errorMessage.isNotEmpty)
              Text(_errorMessage, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 28),
            _buildKeypad(),
            const SizedBox(height: 18),
            TextButton(
              onPressed: _showForgotPinDialog,
              child: Text(appSettings.translate('Forgot PIN?'), style: const TextStyle(color: Color(0xFF38BDF8))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'back'];
    return SizedBox(
      width: 270,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: keys.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 1.25,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
        ),
        itemBuilder: (context, index) {
          final k = keys[index];
          if (k.isEmpty) return const SizedBox.shrink();
          if (k == 'back') {
            return InkWell(
              onTap: _onBackspace,
              borderRadius: BorderRadius.circular(40),
              child: const Center(child: Icon(Icons.backspace_outlined, size: 26)),
            );
          }
          return InkWell(
            onTap: () => _onKeyPress(k),
            borderRadius: BorderRadius.circular(40),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Theme.of(context).cardColor,
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)],
              ),
              child: Center(
                child: Text(
                  appSettings.localizeNumber(k),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ----------------- Dashboard Analytics Screen -----------------
class DashboardAnalyticsScreen extends StatelessWidget {
  const DashboardAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const String sKey = 'dashboard_screen';

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        double income = appSettings.getTotalIncome();
        double expense = appSettings.getTotalExpense();
        double currentBal = appSettings.getCurrentBalance();
        double loanGiven = appSettings.getTotalGiven();
        double loanTaken = appSettings.getTotalTaken();
        double loanNet = appSettings.getLoanCurrentBalance();
        final isHidden = appSettings.isScreenHidden(sKey);

        Map<String, double> categoryExpense = {};
        for (var txn in appSettings.getFilteredTransactions()) {
          if (txn.type == 'Expense') {
            categoryExpense[txn.category] = (categoryExpense[txn.category] ?? 0) + txn.amount;
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Dashboard Analytics')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  appSettings.setTimeFilter('This Month');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(appSettings.language == 'Bangla'
                          ? 'ড্যাশবোর্ড রিফ্রেশ হয়েছে'
                          : 'Dashboard refreshed'),
                    ),
                  );
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReportActionBar(kind: ReportKind.dashboard),
                const SizedBox(height: 12),
                Text(
                  appSettings.translate('Financial Overview Summary'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        appSettings.translate('Total Income'),
                        appSettings.formatAmount(income, sKey, prefix: appSettings.currency),
                        const Color(0xFF10B981),
                        Icons.arrow_downward,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard(
                        appSettings.translate('Total Expense'),
                        appSettings.formatAmount(expense, sKey, prefix: appSettings.currency),
                        const Color(0xFFEF4444),
                        Icons.arrow_upward,
                        isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _statCard(
                  appSettings.translate('Current Balance'),
                  appSettings.formatAmount(currentBal, sKey, prefix: appSettings.currency),
                  const Color(0xFF38BDF8),
                  Icons.account_balance_wallet,
                  isDark,
                  isFullWidth: true,
                ),
                const SizedBox(height: 20),
                Text(
                  appSettings.translate('Loan & Debt Overview'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        appSettings.translate('Total Loan Given'),
                        appSettings.formatAmount(loanGiven, sKey, prefix: appSettings.currency),
                        Colors.orange,
                        Icons.call_made,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard(
                        appSettings.translate('Total Loan Taken'),
                        appSettings.formatAmount(loanTaken, sKey, prefix: appSettings.currency),
                        Colors.purple,
                        Icons.call_received,
                        isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _statCard(
                  appSettings.translate('Net Loan Balance'),
                  appSettings.formatAmount(loanNet, sKey, prefix: appSettings.currency),
                  loanNet >= 0 ? Colors.teal : Colors.deepOrange,
                  Icons.balance,
                  isDark,
                  isFullWidth: true,
                ),
                const SizedBox(height: 24),
                Text(
                  appSettings.translate('Expense Categories'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (categoryExpense.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No expense data')))
                else
                  ...categoryExpense.entries.map((entry) {
                    double pct = expense > 0 ? (entry.value / expense) : 0;
                    final iconOpt = resolveCategoryIcon(
                      entry.key,
                      customKey: appSettings.categoryIconMap[entry.key],
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(iconOpt.icon, size: 18, color: iconOpt.color),
                                  const SizedBox(width: 8),
                                  Text(appSettings.translate(entry.key), style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Text(
                                '${appSettings.formatAmount(entry.value, sKey, prefix: appSettings.currency)} (${appSettings.localizeNumber((pct * 100).toStringAsFixed(1))}%)',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: pct.clamp(0.0, 1.0),
                            color: iconOpt.color,
                            backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                            minHeight: 7,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String val, Color color, IconData icon, bool isDark, {bool isFullWidth = false}) {
    return Container(
      width: isFullWidth ? double.infinity : null,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 6),
                Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color),
          ),
        ],
      ),
    );
  }
}

// ----------------- Goals Screen -----------------
class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const String sKey = 'goals_screen';

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Goals')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortGoals(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'New-Old', child: Text('Date: New-Old')),
                  const PopupMenuItem(value: 'Old-New', child: Text('Date: Old-New')),
                  const PopupMenuItem(value: 'A-Z', child: Text('Name: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Name: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => _showGoalDialog(context),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.goals),
              ),
              Expanded(
                child: appSettings.goalsList.isEmpty
                    ? Center(
                        child: Text(appSettings.language == 'Bangla'
                            ? 'কোনো লক্ষ্য যুক্ত করা হয়নি'
                            : 'No goals added yet'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: appSettings.goalsList.length,
                        itemBuilder: (context, index) {
                          final g = appSettings.goalsList[index];
                          final accBalance = appSettings.getAccountBalance(g.account);
                          final progress = g.amount > 0 ? (accBalance / g.amount).clamp(0.0, 1.0) : 0.0;

                          return Card(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          g.title,
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (g.hasReminder)
                                            const Padding(
                                              padding: EdgeInsets.only(right: 6),
                                              child: Icon(Icons.notifications_active, size: 18, color: Color(0xFFF59E0B)),
                                            ),
                                          IconButton(
                                            icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                            onPressed: () => _showGoalDialog(context, editIndex: index, existing: g),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                            onPressed: () => appSettings.removeGoal(index),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${appSettings.translate('Goal Amount')}: ${appSettings.formatAmount(g.amount, sKey, prefix: appSettings.currency)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${appSettings.translate('Account')}: ${appSettings.translate(g.account)} (${appSettings.formatAmount(accBalance, sKey, prefix: appSettings.currency)})',
                                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF38BDF8), fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${appSettings.translate('Target Date')}: ${appSettings.formatDateOnly(g.targetDate)}',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 10),
                                  LinearProgressIndicator(
                                    value: progress,
                                    color: const Color(0xFF10B981),
                                    backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                                    minHeight: 7,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showGoalDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showGoalDialog(BuildContext context, {int? editIndex, GoalModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amountCtrl = TextEditingController(text: existing != null ? existing.amount.toString() : '');
    String selectedAccount = existing?.account ?? appSettings.defaultAccountName;
    if (!appSettings.accounts.any((a) => a.name == selectedAccount) && appSettings.accounts.isNotEmpty) {
      selectedAccount = appSettings.accounts.first.name;
    }
    DateTime targetDate = existing?.targetDate ?? DateTime.now().add(const Duration(days: 30));
    bool hasReminder = existing?.hasReminder ?? false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? appSettings.translate('Add Goal') : appSettings.translate('Edit Goal')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Goal Title'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Goal Amount'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedAccount,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Select Account'),
                    border: const OutlineInputBorder(),
                  ),
                  items: appSettings.accounts
                      .map((a) => DropdownMenuItem(value: a.name, child: Text(appSettings.translate(a.name))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedAccount = v);
                  },
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(appSettings.translate('Target Date')),
                  subtitle: Text(appSettings.formatDateOnly(targetDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: targetDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() => targetDate = picked);
                    }
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(appSettings.translate('Set Reminder')),
                  value: hasReminder,
                  activeTrackColor: const Color(0xFF10B981),
                  onChanged: (val) => setDialogState(() => hasReminder = val),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                if (title.isNotEmpty && amt > 0) {
                  if (editIndex != null) {
                    appSettings.updateGoal(
                      editIndex,
                      title: title,
                      amount: amt,
                      account: selectedAccount,
                      targetDate: targetDate,
                      hasReminder: hasReminder,
                    );
                  } else {
                    appSettings.addGoal(
                      title: title,
                      amount: amt,
                      account: selectedAccount,
                      targetDate: targetDate,
                      hasReminder: hasReminder,
                    );
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- Calculators Hub Screen -----------------
class CalculatorsScreen extends StatefulWidget {
  const CalculatorsScreen({super.key});

  @override
  State<CalculatorsScreen> createState() => _CalculatorsScreenState();
}

class _CalculatorsScreenState extends State<CalculatorsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Standard Calculator State
  String _stdDisplay = '0';
  double? _firstOperand;
  String? _operator;
  bool _shouldResetDisplay = false;

  // EMI Calculator State
  final _loanAmountCtrl = TextEditingController(text: '100000');
  final _interestRateCtrl = TextEditingController(text: '10');
  final _tenureMonthsCtrl = TextEditingController(text: '12');
  double _monthlyEmi = 0;
  double _totalPayment = 0;
  double _totalInterest = 0;

  // Percentage / Discount State
  final _baseAmtCtrl = TextEditingController(text: '1000');
  final _pctCtrl = TextEditingController(text: '15');
  double _pctResult = 0;
  double _afterDiscount = 0;

  // Zakat / Savings Goal State
  final _wealthCtrl = TextEditingController(text: '200000');
  double _zakatAmount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _calculateEmi();
    _calculatePct();
    _calculateZakat();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loanAmountCtrl.dispose();
    _interestRateCtrl.dispose();
    _tenureMonthsCtrl.dispose();
    _baseAmtCtrl.dispose();
    _pctCtrl.dispose();
    _wealthCtrl.dispose();
    super.dispose();
  }

  void _onStdButtonPress(String btn) {
    setState(() {
      if (btn == 'C') {
        _stdDisplay = '0';
        _firstOperand = null;
        _operator = null;
        _shouldResetDisplay = false;
      } else if (btn == '⌫') {
        if (_stdDisplay.length > 1) {
          _stdDisplay = _stdDisplay.substring(0, _stdDisplay.length - 1);
        } else {
          _stdDisplay = '0';
        }
      } else if (['+', '-', '×', '÷'].contains(btn)) {
        _firstOperand = double.tryParse(_stdDisplay) ?? 0;
        _operator = btn;
        _shouldResetDisplay = true;
      } else if (btn == '=') {
        if (_firstOperand != null && _operator != null) {
          final second = double.tryParse(_stdDisplay) ?? 0;
          double res = 0;
          if (_operator == '+') res = _firstOperand! + second;
          if (_operator == '-') res = _firstOperand! - second;
          if (_operator == '×') res = _firstOperand! * second;
          if (_operator == '÷') res = second != 0 ? _firstOperand! / second : 0;
          _stdDisplay = res == res.roundToDouble() ? res.toInt().toString() : res.toStringAsFixed(2);
          _firstOperand = null;
          _operator = null;
          _shouldResetDisplay = true;
        }
      } else {
        if (_stdDisplay == '0' || _shouldResetDisplay) {
          _stdDisplay = btn == '.' ? '0.' : btn;
          _shouldResetDisplay = false;
        } else if (btn != '.' || !_stdDisplay.contains('.')) {
          _stdDisplay += btn;
        }
      }
    });
  }

  void _calculateEmi() {
    final p = double.tryParse(_loanAmountCtrl.text) ?? 0;
    final annualRate = double.tryParse(_interestRateCtrl.text) ?? 0;
    final n = int.tryParse(_tenureMonthsCtrl.text) ?? 1;
    if (p <= 0 || n <= 0) {
      setState(() {
        _monthlyEmi = 0;
        _totalPayment = 0;
        _totalInterest = 0;
      });
      return;
    }
    final r = (annualRate / 12) / 100;
    double emi;
    if (r == 0) {
      emi = p / n;
    } else {
      final factor = pow(1 + r, n);
      emi = (p * r * factor) / (factor - 1);
    }
    setState(() {
      _monthlyEmi = emi;
      _totalPayment = emi * n;
      _totalInterest = _totalPayment - p;
    });
  }

  void _calculatePct() {
    final base = double.tryParse(_baseAmtCtrl.text) ?? 0;
    final pct = double.tryParse(_pctCtrl.text) ?? 0;
    setState(() {
      _pctResult = (base * pct) / 100;
      _afterDiscount = base - _pctResult;
    });
  }

  void _calculateZakat() {
    final w = double.tryParse(_wealthCtrl.text) ?? 0;
    setState(() {
      _zakatAmount = w * 0.025;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isBangla = appSettings.language == 'Bangla';
    return Scaffold(
      appBar: AppBar(
        title: Text(appSettings.translate('Calculators')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(text: isBangla ? 'সাধারণ' : 'Standard'),
            const Tab(text: 'EMI'),
            Tab(text: isBangla ? 'শতাংশ / ছাড়' : '% / Discount'),
            Tab(text: isBangla ? 'যাকাত (২.৫%)' : 'Zakat (2.5%)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStandardCalc(isBangla),
          _buildEmiCalc(isBangla),
          _buildPctCalc(isBangla),
          _buildZakatCalc(isBangla),
        ],
      ),
    );
  }

  Widget _buildStandardCalc(bool isBangla) {
    final buttons = [
      'C', '÷', '×', '⌫',
      '7', '8', '9', '-',
      '4', '5', '6', '+',
      '1', '2', '3', '=',
      '0', '.', '', '',
    ];
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (_operator != null && _firstOperand != null)
                  Text(
                    '${appSettings.currency}${appSettings.localizeNumber(_firstOperand)} $_operator',
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                Text(
                  appSettings.localizeNumber(_stdDisplay),
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              itemCount: buttons.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.2,
              ),
              itemBuilder: (context, idx) {
                final b = buttons[idx];
                if (b.isEmpty) return const SizedBox.shrink();
                final isOp = ['C', '÷', '×', '-', '+', '=', '⌫'].contains(b);
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: b == '='
                        ? const Color(0xFF10B981)
                        : (isOp ? const Color(0xFF38BDF8).withValues(alpha: 0.2) : Theme.of(context).cardColor),
                    foregroundColor: b == '='
                        ? Colors.white
                        : (isOp ? const Color(0xFF0284C7) : null),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _onStdButtonPress(b),
                  child: Text(
                    appSettings.localizeNumber(b),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmiCalc(bool isBangla) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _loanAmountCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'লোনের পরিমাণ (${appSettings.currency})' : 'Loan Amount (${appSettings.currency})',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculateEmi(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _interestRateCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'বার্ষিক সুদের হার (%)' : 'Annual Interest Rate (%)',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculateEmi(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tenureMonthsCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'মেয়াদ (মাস)' : 'Tenure (Months)',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculateEmi(),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
            ),
            child: Column(
              children: [
                Text(
                  isBangla ? 'মাসিক কিস্তি (EMI)' : 'Monthly EMI',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Text(
                  '${appSettings.currency}${appSettings.localizeNumber(_monthlyEmi.toStringAsFixed(2))}',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isBangla ? 'মোট সুদ:' : 'Total Interest:'),
                    Text('${appSettings.currency}${appSettings.localizeNumber(_totalInterest.toStringAsFixed(2))}'),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isBangla ? 'মোট পরিশোধ:' : 'Total Payment:'),
                    Text(
                      '${appSettings.currency}${appSettings.localizeNumber(_totalPayment.toStringAsFixed(2))}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPctCalc(bool isBangla) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _baseAmtCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'মূল পরিমাণ (${appSettings.currency})' : 'Base Amount (${appSettings.currency})',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculatePct(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pctCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'শতাংশ / ছাড় (%)' : 'Percentage / Discount (%)',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculatePct(),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  isBangla ? 'শতাংশের পরিমাণ' : 'Percentage Value',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Text(
                  '${appSettings.currency}${appSettings.localizeNumber(_pctResult.toStringAsFixed(2))}',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(isBangla ? 'ছাড়ের পর মূল্য:' : 'After Discount:'),
                    Text(
                      '${appSettings.currency}${appSettings.localizeNumber(_afterDiscount.toStringAsFixed(2))}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildZakatCalc(bool isBangla) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _wealthCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: isBangla ? 'মোট যাকাতযোগ্য সম্পদ (${appSettings.currency})' : 'Total Zakatable Wealth (${appSettings.currency})',
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => _calculateZakat(),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  isBangla ? 'আনুমানিক যাকাত (২.৫%)' : 'Estimated Zakat (2.5%)',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Text(
                  '${appSettings.currency}${appSettings.localizeNumber(_zakatAmount.toStringAsFixed(2))}',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- Drawer Navigation Menu -----------------
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Drawer(
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white24,
                      backgroundImage: appSettings.profileImagePath.isNotEmpty
                          ? FileImage(File(appSettings.profileImagePath))
                          : null,
                      child: appSettings.profileImagePath.isEmpty
                          ? const Icon(Icons.account_balance_wallet, color: Colors.white, size: 28)
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      appSettings.getAppTitle(),
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      appSettings.profileName,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              _drawerTile(
                context,
                icon: Icons.dashboard,
                title: appSettings.translate('Dashboard Analytics'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DashboardAnalyticsScreen()));
                },
              ),
              _drawerTile(
                context,
                icon: Icons.flag,
                title: appSettings.translate('Goals'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen()));
                },
              ),
              _drawerTile(
                context,
                icon: Icons.calculate,
                title: appSettings.translate('Calculators'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorsScreen()));
                },
              ),
              _drawerTile(
                context,
                icon: Icons.category,
                title: appSettings.translate('Categories'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen()));
                },
              ),
              _drawerTile(
                context,
                icon: Icons.account_balance,
                title: appSettings.translate('Accounts'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountsScreen()));
                },
              ),
              const Divider(),
              _drawerTile(
                context,
                icon: Icons.brightness_6,
                title: appSettings.translate('Theme'),
                onTap: () {
                  Navigator.pop(context);
                  _showThemeModal(context);
                },
              ),
              _drawerTile(
                context,
                icon: Icons.language,
                title: appSettings.translate('Language'),
                onTap: () {
                  Navigator.pop(context);
                  _showLanguageModal(context);
                },
              ),
              _drawerTile(
                context,
                icon: Icons.settings,
                title: appSettings.translate('Settings'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                },
              ),
              _drawerTile(
                context,
                icon: Icons.info_outline,
                title: appSettings.translate('About App'),
                onTap: () {
                  Navigator.pop(context);
                  _showAboutDialog(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _drawerTile(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF10B981)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      onTap: onTap,
    );
  }

  void _showThemeModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.phone_android),
              title: Text(appSettings.translate('System Default')),
              trailing: appSettings.themeMode == ThemeMode.system ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.system);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny),
              title: Text(appSettings.language == 'Bangla' ? 'লাইট থিম' : 'Light Theme'),
              trailing: appSettings.themeMode == ThemeMode.light ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.light);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.nightlight_round),
              title: Text(appSettings.language == 'Bangla' ? 'ডার্ক থিম' : 'Dark Theme'),
              trailing: appSettings.themeMode == ThemeMode.dark ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.dark);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.settings_suggest),
              title: Text(appSettings.translate('System Default')),
              trailing: appSettings.languagePreference == 'System Default'
                  ? const Icon(Icons.check, color: Color(0xFF10B981))
                  : null,
              onTap: () {
                appSettings.setLanguage('System Default');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('বাংলা (Bangla)'),
              trailing: appSettings.languagePreference == 'Bangla'
                  ? const Icon(Icons.check, color: Color(0xFF10B981))
                  : null,
              onTap: () {
                appSettings.setLanguage('Bangla');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('English'),
              trailing: appSettings.languagePreference == 'English'
                  ? const Icon(Icons.check, color: Color(0xFF10B981))
                  : null,
              onTap: () {
                appSettings.setLanguage('English');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('العربية (Arabic)'),
              trailing: appSettings.languagePreference == 'Arabic'
                  ? const Icon(Icons.check, color: Color(0xFF10B981))
                  : null,
              onTap: () {
                appSettings.setLanguage('Arabic');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: appSettings.getAppTitle(),
      applicationVersion: appSettings.translate('Version 1.0.0'),
      applicationIcon: const Icon(Icons.account_balance_wallet, size: 42, color: Color(0xFF10B981)),
      children: [
        Text(
          appSettings.language == 'Bangla'
              ? 'ব্যক্তিগত আয়-ব্যয়, বাজেট, সেভিংস ও লোন ম্যানেজ করার জন্য একটি সহজ ও পূর্ণাঙ্গ অ্যাপ।'
              : 'A complete personal finance tracker for managing income, expenses, budgets, savings, and loans.',
        ),
      ],
    );
  }
}

// ----------------- Main Home Screen -----------------
class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      appSettings.resetAllHiddenAmounts();
    }
  }

  final List<Widget> _pages = [
    const HomeDashboardView(),
    const LoanScreen(),
    const TransactionsScreen(),
    const ReportsScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          drawer: const AppDrawer(),
          body: _pages[_selectedIndex],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -2))],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(0, Icons.home_rounded, appSettings.translate('Account')),
                    _buildNavItem(1, Icons.handshake_outlined, appSettings.translate('Loan')),
                    _buildCenterAddButton(),
                    _buildNavItem(2, Icons.receipt_long_rounded, appSettings.translate('Transactions')),
                    _buildNavItem(3, Icons.pie_chart_rounded, appSettings.translate('Report')),
                    _buildNavItem(4, Icons.person_rounded, appSettings.translate('Profile')),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    const activeColor = Color(0xFF10B981);
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: isSelected ? activeColor : Colors.grey),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? activeColor : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterAddButton() {
    return GestureDetector(
      onTap: () => showAddTransactionModal(context),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFF10B981),
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: const Color(0xFF10B981).withValues(alpha: 0.35), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 26),
      ),
    );
  }
}

// ----------------- 1. Home Dashboard View -----------------
class HomeDashboardView extends StatefulWidget {
  const HomeDashboardView({super.key});

  @override
  State<HomeDashboardView> createState() => _HomeDashboardViewState();
}

class _HomeDashboardViewState extends State<HomeDashboardView> {
  static const String sKey = 'home_dashboard';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        double currentBal = appSettings.getCurrentBalance();
        double totalIncome = appSettings.getTotalIncome();
        double totalExpense = appSettings.getTotalExpense();
        final isHidden = appSettings.isScreenHidden(sKey);

        String filterLabel = appSettings.translate(appSettings.timeFilter);
        if (appSettings.timeFilter == 'Custom Months') {
          filterLabel = '${appSettings.getLocalizedMonth(appSettings.selectedMonthIndex)} ${appSettings.localizeNumber(appSettings.selectedYear)}';
        } else if (appSettings.timeFilter == 'Custom Years') {
          filterLabel = '${appSettings.translate('Year')}: ${appSettings.localizeNumber(appSettings.selectedYear)}';
        } else if (appSettings.timeFilter == 'Custom Range' &&
            appSettings.customStartDate != null &&
            appSettings.customEndDate != null) {
          filterLabel =
              '${appSettings.formatDateOnly(appSettings.customStartDate!)} → ${appSettings.formatDateOnly(appSettings.customEndDate!)}';
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          appSettings.getAppTitle(),
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                          tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                          onPressed: () => appSettings.toggleScreenHide(sKey),
                        ),
                        IconButton(
                          icon: const Icon(Icons.notifications_none),
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderScreen())),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            appSettings.translate('Current Balance'),
                            style: const TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (val) {
                              if (val == 'Custom Months') {
                                _pickMonthYear(context);
                              } else if (val == 'Custom Years') {
                                _pickYearOnly(context);
                              } else if (val == 'Custom Range') {
                                _pickDateRange(context);
                              } else {
                                appSettings.setTimeFilter(val);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(value: 'This Month', child: Text(appSettings.translate('This Month'))),
                              PopupMenuItem(value: 'Custom Months', child: Text(appSettings.translate('Custom Months'))),
                              PopupMenuItem(value: 'Custom Years', child: Text(appSettings.translate('Custom Years'))),
                              PopupMenuItem(value: 'Custom Range', child: Text(appSettings.translate('Custom Range'))),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white10 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.calendar_today, size: 13, color: Color(0xFF10B981)),
                                  const SizedBox(width: 5),
                                  Text(filterLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                                  const Icon(Icons.arrow_drop_down, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        appSettings.formatAmount(currentBal, sKey, prefix: appSettings.currency),
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.arrow_downward, color: Color(0xFF10B981), size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(appSettings.translate('Income'), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                        Text(
                                          appSettings.formatAmount(totalIncome, sKey, prefix: appSettings.currency),
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.arrow_upward, color: Color(0xFFEF4444), size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(appSettings.translate('Expense'), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                        Text(
                                          appSettings.formatAmount(totalExpense, sKey, prefix: appSettings.currency),
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  appSettings.translate('Quick Access'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    _quickItem(context, Icons.pie_chart_outline, appSettings.translate('Budget'), const Color(0xFF38BDF8), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const BudgetScreen()));
                    }, isDark),
                    _quickItem(context, Icons.notifications_active_outlined, appSettings.translate('Reminder'), const Color(0xFFF59E0B), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ReminderScreen()));
                    }, isDark),
                    _quickItem(context, Icons.repeat, appSettings.translate('Repeat'), const Color(0xFF8B5CF6), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const RepeatScreen()));
                    }, isDark),
                    _quickItem(context, Icons.savings_outlined, appSettings.translate('Savings'), const Color(0xFF10B981), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const SavingsScreen()));
                    }, isDark),
                    _quickItem(context, Icons.shopping_cart_outlined, appSettings.translate('Shopping'), const Color(0xFFEC4899), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ShoppingScreen()));
                    }, isDark),
                    _quickItem(context, Icons.flag_outlined, appSettings.translate('Goals'), const Color(0xFF14B8A6), () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen()));
                    }, isDark),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  appSettings.translate('Recent Transactions'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (appSettings.transactions.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No transactions yet')))
                else
                  ...appSettings.transactions.take(5).map((txn) {
                    bool isInc = txn.type == 'Income';
                    final iconOpt = resolveCategoryIcon(
                      txn.category,
                      customKey: appSettings.categoryIconMap[txn.category],
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: (isInc ? const Color(0xFF10B981) : iconOpt.color).withValues(alpha: 0.15),
                            child: Icon(
                              isInc ? Icons.arrow_downward : iconOpt.icon,
                              color: isInc ? const Color(0xFF10B981) : iconOpt.color,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  txn.description.isNotEmpty
                                      ? appSettings.translate(txn.description)
                                      : appSettings.translate(txn.category),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${appSettings.translate(txn.category)} • ${appSettings.translate(txn.account)} • ${appSettings.formatDateOnly(txn.date)}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${isInc ? '+' : '-'}${appSettings.formatAmount(txn.amount, sKey, prefix: appSettings.currency)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isInc ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _quickItem(BuildContext context, IconData icon, String label, Color color, VoidCallback onTap, bool isDark) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _pickMonthYear(BuildContext context) {
    int tempMonth = appSettings.selectedMonthIndex;
    int tempYear = appSettings.selectedYear;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${appSettings.translate('Month')} & ${appSettings.translate('Year')}'),
          content: Row(
            children: [
              Expanded(
                child: DropdownButton<int>(
                  value: tempMonth,
                  isExpanded: true,
                  items: List.generate(12, (i) => i + 1)
                      .map((m) => DropdownMenuItem(value: m, child: Text(appSettings.getLocalizedMonth(m))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempMonth = v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButton<int>(
                  value: tempYear,
                  isExpanded: true,
                  items: List.generate(15, (i) => 2020 + i)
                      .map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempYear = v);
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                appSettings.setMonthYear(tempMonth, tempYear);
                appSettings.setTimeFilter('Custom Months');
                Navigator.pop(ctx);
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _pickYearOnly(BuildContext context) {
    int tempYear = appSettings.selectedYear;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(appSettings.translate('Year')),
          content: DropdownButton<int>(
            value: tempYear,
            isExpanded: true,
            items: List.generate(15, (i) => 2020 + i)
                .map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y))))
                .toList(),
            onChanged: (v) {
              if (v != null) setDialogState(() => tempYear = v);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                appSettings.setMonthYear(appSettings.selectedMonthIndex, tempYear);
                appSettings.setTimeFilter('Custom Years');
                Navigator.pop(ctx);
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    DateTime start = appSettings.customStartDate ?? DateTime.now().subtract(const Duration(days: 7));
    DateTime end = appSettings.customEndDate ?? DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(appSettings.translate('Custom Range')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(appSettings.translate('Start Date')),
                subtitle: Text(appSettings.formatDateOnly(start)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: start,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setDialogState(() => start = d);
                },
              ),
              ListTile(
                title: Text(appSettings.translate('End Date')),
                subtitle: Text(appSettings.formatDateOnly(end)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: end,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setDialogState(() => end = d);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                appSettings.setCustomDateRange(start, end);
                appSettings.setTimeFilter('Custom Range');
                Navigator.pop(ctx);
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- 2. Loan Screen -----------------
class LoanScreen extends StatefulWidget {
  const LoanScreen({super.key});

  @override
  State<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends State<LoanScreen> {
  String _filterType = 'All';
  String _searchQuery = '';
  static const String sKey = 'loan_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        double totalGiven = appSettings.getTotalGiven();
        double totalTaken = appSettings.getTotalTaken();
        double netBalance = appSettings.getLoanCurrentBalance();
        final isHidden = appSettings.isScreenHidden(sKey);

        List<LoanItem> filteredLoans = appSettings.loans.where((l) {
          bool matchesFilter = true;
          if (_filterType == 'Given') matchesFilter = l.type == 'Given' && !l.isPaid;
          if (_filterType == 'Taken') matchesFilter = l.type == 'Taken' && !l.isPaid;
          if (_filterType == 'Paid') matchesFilter = l.isPaid;

          bool matchesSearch = l.personName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              l.account.toLowerCase().contains(_searchQuery.toLowerCase());
          return matchesFilter && matchesSearch;
        }).toList();

        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          appSettings.translate('Loan & Debt'),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                          tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                          onPressed: () => appSettings.toggleScreenHide(sKey),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.sort),
                          onSelected: (val) => appSettings.sortLoans(val),
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'New-Old', child: Text('Date: New-Old')),
                            const PopupMenuItem(value: 'Old-New', child: Text('Date: Old-New')),
                            const PopupMenuItem(value: 'A-Z', child: Text('Name: A-Z')),
                            const PopupMenuItem(value: 'Z-A', child: Text('Name: Z-A')),
                            const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                            const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () => _showAddLoanDialog(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ReportActionBar(kind: ReportKind.loan),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _loanSummaryBox(
                            appSettings.translate('Total Loan Given'),
                            appSettings.formatAmount(totalGiven, sKey, prefix: appSettings.currency),
                            Colors.orange,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _loanSummaryBox(
                            appSettings.translate('Total Loan Taken'),
                            appSettings.formatAmount(totalTaken, sKey, prefix: appSettings.currency),
                            Colors.purple,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Net Loan Balance'), style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                          appSettings.formatAmount(netBalance, sKey, prefix: appSettings.currency),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: netBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: ['All', 'Given', 'Taken', 'Paid'].map((type) {
                    bool active = _filterType == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(appSettings.translate(type), style: TextStyle(fontSize: 12, color: active ? Colors.white : null)),
                        selected: active,
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (_) => setState(() => _filterType = type),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: appSettings.language == 'Bangla' ? 'ব্যক্তির নাম খুঁজুন...' : 'Search person name...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              Expanded(
                child: filteredLoans.isEmpty
                    ? Center(child: Text(appSettings.translate('No loans found')))
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredLoans.length,
                        itemBuilder: (context, index) {
                          final loan = filteredLoans[index];
                          bool isGiven = loan.type == 'Given';
                          return Card(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isGiven ? Colors.orange : Colors.purple).withValues(alpha: 0.15),
                                child: Icon(
                                  isGiven ? Icons.call_made : Icons.call_received,
                                  color: isGiven ? Colors.orange : Colors.purple,
                                ),
                              ),
                              title: Text(loan.personName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${appSettings.translate(loan.type)} • ${appSettings.translate(loan.account)} • ${appSettings.formatDateOnly(loan.date)}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        appSettings.formatAmount(loan.amount, sKey, prefix: appSettings.currency),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: loan.isPaid ? Colors.grey : (isGiven ? Colors.orange : Colors.purple),
                                          decoration: loan.isPaid ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => appSettings.toggleLoanStatus(loan.id),
                                        child: Text(
                                          loan.isPaid ? appSettings.translate('Paid') : 'Mark Paid',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: loan.isPaid ? const Color(0xFF10B981) : Colors.blue,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == 'edit') {
                                        _showAddLoanDialog(context, existingLoan: loan);
                                      } else if (val == 'delete') {
                                        appSettings.removeLoanById(loan.id);
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _loanSummaryBox(String title, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 15)),
        ],
      ),
    );
  }

  void _showAddLoanDialog(BuildContext context, {LoanItem? existingLoan}) {
    final personCtrl = TextEditingController(text: existingLoan?.personName ?? '');
    final amountCtrl = TextEditingController(text: existingLoan != null ? existingLoan.amount.toString() : '');
    String type = existingLoan?.type ?? 'Given';
    String selectedAccount = existingLoan?.account ?? appSettings.defaultAccountName;
    if (!appSettings.accounts.any((a) => a.name == selectedAccount) && appSettings.accounts.isNotEmpty) {
      selectedAccount = appSettings.accounts.first.name;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existingLoan == null
              ? appSettings.translate('Add New Loan / Debt')
              : appSettings.translate('Edit Loan / Debt')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: personCtrl,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Person Name'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Amount'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: InputDecoration(labelText: appSettings.translate('Type'), border: const OutlineInputBorder()),
                  items: [
                    DropdownMenuItem(value: 'Given', child: Text(appSettings.translate('Given'))),
                    DropdownMenuItem(value: 'Taken', child: Text(appSettings.translate('Taken'))),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedAccount,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Select Account'),
                    border: const OutlineInputBorder(),
                  ),
                  items: appSettings.accounts
                      .map((a) => DropdownMenuItem(value: a.name, child: Text(appSettings.translate(a.name))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedAccount = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                final name = personCtrl.text.trim();
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                if (name.isNotEmpty && amt > 0) {
                  if (existingLoan != null) {
                    appSettings.updateLoanWithAccount(existingLoan.id, name, amt, type, selectedAccount);
                  } else {
                    appSettings.addLoanWithAccount(
                      LoanItem(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        personName: name,
                        amount: amt,
                        type: type,
                        account: selectedAccount,
                        date: DateTime.now(),
                      ),
                    );
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- 3. Transactions Screen -----------------
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _searchQuery = '';
  String _typeFilter = 'All';
  static const String sKey = 'transactions_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        final list = appSettings.transactions.where((t) {
          bool matchesType = _typeFilter == 'All' || t.type == _typeFilter;
          bool matchesSearch = t.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              t.account.toLowerCase().contains(_searchQuery.toLowerCase());
          return matchesType && matchesSearch;
        }).toList();

        return SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          appSettings.translate('All Transactions'),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                          tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                          onPressed: () => appSettings.toggleScreenHide(sKey),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.sort),
                          onSelected: (val) => appSettings.sortTransactions(val),
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'New-Old', child: Text('Date: New-Old')),
                            const PopupMenuItem(value: 'Old-New', child: Text('Date: Old-New')),
                            const PopupMenuItem(value: 'A-Z', child: Text('Category: A-Z')),
                            const PopupMenuItem(value: 'Z-A', child: Text('Category: Z-A')),
                            const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                            const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () => showAddTransactionModal(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ReportActionBar(kind: ReportKind.transactions),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: ['All', 'Income', 'Expense'].map((type) {
                    bool active = _typeFilter == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(appSettings.translate(type), style: TextStyle(fontSize: 12, color: active ? Colors.white : null)),
                        selected: active,
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (_) => setState(() => _typeFilter = type),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: appSettings.translate('Search (note, category)...'),
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('No transactions found'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        itemBuilder: (context, idx) {
                          final txn = list[idx];
                          bool isInc = txn.type == 'Income';
                          final iconOpt = resolveCategoryIcon(
                            txn.category,
                            customKey: appSettings.categoryIconMap[txn.category],
                          );
                          return Card(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isInc ? const Color(0xFF10B981) : iconOpt.color).withValues(alpha: 0.15),
                                child: Icon(
                                  isInc ? Icons.arrow_downward : iconOpt.icon,
                                  color: isInc ? const Color(0xFF10B981) : iconOpt.color,
                                ),
                              ),
                              title: Text(
                                txn.description.isNotEmpty
                                    ? appSettings.translate(txn.description)
                                    : appSettings.translate(txn.category),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${appSettings.translate(txn.category)} • ${appSettings.translate(txn.account)} • ${appSettings.formatDateOnly(txn.date)}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${isInc ? '+' : '-'}${appSettings.formatAmount(txn.amount, sKey, prefix: appSettings.currency)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isInc ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == 'edit') {
                                        showAddTransactionModal(context, existingTxn: txn);
                                      } else if (val == 'delete') {
                                        appSettings.removeTransactionById(txn.id);
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                      const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ----------------- 4. Reports Screen -----------------
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});
  static const String sKey = 'reports_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        double income = appSettings.getTotalIncome();
        double expense = appSettings.getTotalExpense();
        double budget = appSettings.monthlyBudget > 0 ? appSettings.monthlyBudget : 15000.0;
        double progress = (expense / budget).clamp(0.0, 1.0);
        final isHidden = appSettings.isScreenHidden(sKey);

        Map<String, double> catMap = {};
        for (var t in appSettings.getFilteredTransactions()) {
          if (t.type == 'Expense') catMap[t.category] = (catMap[t.category] ?? 0) + t.amount;
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          appSettings.translate('Reports & Analysis'),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                      tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                      onPressed: () => appSettings.toggleScreenHide(sKey),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ReportActionBar(kind: ReportKind.statement),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appSettings.translate('Monthly Budget Overview'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${appSettings.translate('Spent')}: ${appSettings.formatAmount(expense, sKey, prefix: appSettings.currency)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            '${appSettings.translate('Budget:')} ${appSettings.formatAmount(budget, sKey, prefix: appSettings.currency)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        color: progress > 0.85 ? Colors.red : const Color(0xFF10B981),
                        backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${appSettings.translate('Total Income:')} ${appSettings.formatAmount(income, sKey, prefix: appSettings.currency)}',
                            style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                          Text(
                            '${appSettings.translate('Total Expense:')} ${appSettings.formatAmount(expense, sKey, prefix: appSettings.currency)}',
                            style: const TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(appSettings.translate('Expense Categories'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                if (catMap.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No expenses recorded')))
                else
                  ...catMap.entries.map((e) {
                    final iconOpt = resolveCategoryIcon(
                      e.key,
                      customKey: appSettings.categoryIconMap[e.key],
                    );
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(iconOpt.icon, size: 18, color: iconOpt.color),
                              const SizedBox(width: 8),
                              Text(appSettings.translate(e.key), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Text(
                            appSettings.formatAmount(e.value, sKey, prefix: appSettings.currency),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444)),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ----------------- 5. Profile Screen -----------------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Builder(
                      builder: (ctx) => IconButton(
                        icon: const Icon(Icons.menu),
                        onPressed: () => Scaffold.of(ctx).openDrawer(),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      appSettings.translate('Profile & Settings'),
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.15),
                        backgroundImage: appSettings.profileImagePath.isNotEmpty
                            ? FileImage(File(appSettings.profileImagePath))
                            : null,
                        child: appSettings.profileImagePath.isEmpty
                            ? const Icon(Icons.person, size: 42, color: Color(0xFF10B981))
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(appSettings.profileName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text(appSettings.profileEmail, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const SizedBox(height: 6),
                      Text(
                        '${appSettings.translate('Gender')}: ${appSettings.translate(appSettings.profileGender)} | ${appSettings.translate('DOB')}: ${appSettings.localizeNumber(appSettings.profileBirthDate)}',
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      Text(
                        '${appSettings.translate('Mobile')}: ${appSettings.localizeNumber(appSettings.profileMobile)}',
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () => _showEditProfileModal(context),
                        icon: const Icon(Icons.edit, size: 16),
                        label: Text(appSettings.translate('Edit Profile')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _profileTile(context, Icons.lock_outline, appSettings.translate('Privacy & Security'), () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()));
                }, isDark),
                _profileTile(context, Icons.notifications_none, appSettings.translate('Notification Settings'), () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()));
                }, isDark),
                _profileTile(context, Icons.language, appSettings.translate('Language'), () {
                  _showLanguageModal(context);
                }, isDark),
                _profileTile(context, Icons.brightness_6, appSettings.translate('Theme'), () {
                  _showThemeModal(context);
                }, isDark),
                _profileTile(context, Icons.settings, appSettings.translate('Settings'), () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
                }, isDark),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PinLockScreen()));
                    },
                    icon: const Icon(Icons.logout),
                    label: Text(appSettings.translate('Sign Out')),
                  ),
                ),
                const SizedBox(height: 12),
                Text(appSettings.translate('Version 1.0.0'), style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileTile(BuildContext context, IconData icon, String title, VoidCallback onTap, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF10B981)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showEditProfileModal(BuildContext context) {
    final nameCtrl = TextEditingController(text: appSettings.profileName);
    final emailCtrl = TextEditingController(text: appSettings.profileEmail);
    final dobCtrl = TextEditingController(text: appSettings.profileBirthDate);
    final mobileCtrl = TextEditingController(text: appSettings.profileMobile);
    String gender = appSettings.profileGender;
    if (!['Male', 'Female', 'Other'].contains(gender)) gender = 'Male';
    String pickedImagePath = appSettings.profileImagePath;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(appSettings.translate('Edit Profile')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picker = ImagePicker();
                    final XFile? file = await picker.pickImage(source: ImageSource.gallery);
                    if (file != null) {
                      setDialogState(() => pickedImagePath = file.path);
                    }
                  },
                  child: CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.15),
                    backgroundImage: pickedImagePath.isNotEmpty ? FileImage(File(pickedImagePath)) : null,
                    child: pickedImagePath.isEmpty
                        ? const Icon(Icons.camera_alt, size: 28, color: Color(0xFF10B981))
                        : null,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  appSettings.language == 'Bangla' ? 'ছবি পরিবর্তন করতে ট্যাপ করুন' : 'Tap to change photo',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: appSettings.translate('Name'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: appSettings.translate('Email'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: gender,
                  decoration: InputDecoration(labelText: appSettings.translate('Gender'), border: const OutlineInputBorder()),
                  items: ['Male', 'Female', 'Other']
                      .map((g) => DropdownMenuItem(value: g, child: Text(appSettings.translate(g))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => gender = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dobCtrl,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Birth Date (DD-MM-YYYY)'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: appSettings.translate('Mobile Number'), border: const OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                appSettings.updateProfile(
                  name: nameCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                  gender: gender,
                  birthDate: dobCtrl.text.trim(),
                  mobile: mobileCtrl.text.trim(),
                  imagePath: pickedImagePath,
                );
                Navigator.pop(ctx);
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(appSettings.translate('System Default')),
              trailing: appSettings.languagePreference == 'System Default'
                  ? const Icon(Icons.check, color: Color(0xFF10B981))
                  : null,
              onTap: () {
                appSettings.setLanguage('System Default');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('বাংলা (Bangla)'),
              trailing: appSettings.languagePreference == 'Bangla' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setLanguage('Bangla');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('English'),
              trailing: appSettings.languagePreference == 'English' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setLanguage('English');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('العربية (Arabic)'),
              trailing: appSettings.languagePreference == 'Arabic' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setLanguage('Arabic');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(appSettings.translate('System Default')),
              trailing: appSettings.themeMode == ThemeMode.system ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.system);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: Text(appSettings.language == 'Bangla' ? 'লাইট থিম' : 'Light Theme'),
              trailing: appSettings.themeMode == ThemeMode.light ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.light);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: Text(appSettings.language == 'Bangla' ? 'ডার্ক থিম' : 'Dark Theme'),
              trailing: appSettings.themeMode == ThemeMode.dark ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
              onTap: () {
                appSettings.setTheme(ThemeMode.dark);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- Privacy & Security Screen -----------------
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  late bool _face;
  late bool _fingerprint;
  late bool _none;
  late bool _pattern;
  late bool _pin;
  late TextEditingController _pinCtrl;

  @override
  void initState() {
    super.initState();
    _face = appSettings.useFaceLock;
    _fingerprint = appSettings.useFingerprint;
    _none = appSettings.useNoneLock;
    _pattern = appSettings.usePatternLock;
    _pin = appSettings.usePinLock;
    _pinCtrl = TextEditingController(text: appSettings.appPin);
  }

  void _selectLockMode(String mode) {
    setState(() {
      _face = (mode == 'face');
      _fingerprint = (mode == 'fingerprint');
      _none = (mode == 'none');
      _pattern = (mode == 'pattern');
      _pin = (mode == 'pin');
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appSettings.translate('Privacy & Security'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(appSettings.translate('Security Options'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          SwitchListTile(
            title: Text(appSettings.translate('Face Unlock')),
            subtitle: Text(appSettings.translate('Scan & unlock with camera')),
            value: _face,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (v) => _selectLockMode(v ? 'face' : 'none'),
          ),
          SwitchListTile(
            title: Text(appSettings.translate('Fingerprint Sensor')),
            subtitle: Text(appSettings.translate('Unlock using device fingerprint')),
            value: _fingerprint,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (v) => _selectLockMode(v ? 'fingerprint' : 'none'),
          ),
          SwitchListTile(
            title: Text(appSettings.translate('None (No Lock)')),
            subtitle: Text(appSettings.translate('Bypass lock screen security')),
            value: _none,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (v) {
              if (v) {
                _selectLockMode('none');
              } else {
                _selectLockMode('pin');
              }
            },
          ),
          SwitchListTile(
            title: Text(appSettings.translate('Pattern Lock')),
            subtitle: Text(appSettings.translate('Draw a secure pattern shape')),
            value: _pattern,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (v) => _selectLockMode(v ? 'pattern' : 'none'),
          ),
          SwitchListTile(
            title: Text(appSettings.translate('PIN Code Lock')),
            subtitle: Text(appSettings.translate('Use a 4-digit numeric code')),
            value: _pin,
            activeTrackColor: const Color(0xFF10B981),
            onChanged: (v) => _selectLockMode(v ? 'pin' : 'none'),
          ),
          const Divider(height: 24),
          Text(appSettings.translate('Change PIN Code'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(labelText: appSettings.translate('4-Digit App PIN'), border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              if (_pinCtrl.text.trim().length == 4) {
                appSettings.updatePin(_pinCtrl.text.trim());
              }
              appSettings.updateSecurityToggles(
                face: _face,
                fingerprint: _fingerprint,
                none: _none,
                pattern: _pattern,
                pin: _pin,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(appSettings.language == 'Bangla'
                      ? 'নিরাপত্তা সেটিংস সংরক্ষিত হয়েছে!'
                      : 'Security settings saved!'),
                ),
              );
              Navigator.pop(context);
            },
            child: Text(appSettings.translate('Save Changes')),
          ),
        ],
      ),
    );
  }
}

// ----------------- Notification Settings Screen -----------------
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(title: Text(appSettings.translate('Notification Settings'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(appSettings.translate('Manage App Alerts & Reminders'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              SwitchListTile(
                title: Text(appSettings.translate('Daily Transaction Reminder')),
                subtitle: Text(appSettings.translate('Get reminded to record daily expenses')),
                value: appSettings.dailyReminder,
                activeTrackColor: const Color(0xFF10B981),
                onChanged: (v) => appSettings.toggleNotification('daily', v),
              ),
              SwitchListTile(
                title: Text(appSettings.translate('Budget Limit Alert')),
                subtitle: Text(appSettings.translate('Notify when expenses reach near budget limit')),
                value: appSettings.budgetAlert,
                activeTrackColor: const Color(0xFF10B981),
                onChanged: (v) => appSettings.toggleNotification('budget', v),
              ),
              SwitchListTile(
                title: Text(appSettings.translate('Loan Payment Due Alert')),
                subtitle: Text(appSettings.translate('Alert on upcoming loan settlement dates')),
                value: appSettings.loanAlert,
                activeTrackColor: const Color(0xFF10B981),
                onChanged: (v) => appSettings.toggleNotification('loan', v),
              ),
              const Divider(height: 24),
              Text(appSettings.translate('Notification Sound & Alert Tone'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.music_note, color: Color(0xFF10B981)),
                title: Text(appSettings.translate('Default')),
                trailing: appSettings.notificationSound == 'Default' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () => appSettings.setNotificationSound('Default'),
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active, color: Color(0xFF10B981)),
                title: Text(appSettings.translate('App Chime')),
                trailing: appSettings.notificationSound == 'App Chime' ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () => appSettings.setNotificationSound('App Chime'),
              ),
              ListTile(
                leading: const Icon(Icons.library_music, color: Color(0xFF10B981)),
                title: Text(appSettings.translate('Custom from Device Memory')),
                subtitle: Text(appSettings.notificationSound.startsWith('Custom:') ? appSettings.notificationSound : 'Pick audio file'),
                trailing: appSettings.notificationSound.startsWith('Custom:') ? const Icon(Icons.check, color: Color(0xFF10B981)) : null,
                onTap: () {
                  appSettings.setNotificationSound('Custom: Ringtone.mp3');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(appSettings.language == 'Bangla'
                          ? 'কাস্টম টোন সিলেক্ট করা হয়েছে'
                          : 'Custom ringtone selected'),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ----------------- Sub-Screens -----------------
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Categories')),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortCategories(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Name: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Name: Z-A')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showCategoryDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.categories),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.categories.length,
                  itemBuilder: (context, idx) {
                    final cat = appSettings.categories[idx];
                    final iconOpt = resolveCategoryIcon(cat, customKey: appSettings.categoryIconMap[cat]);
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: iconOpt.color.withValues(alpha: 0.15),
                          child: Icon(iconOpt.icon, color: iconOpt.color),
                        ),
                        title: Text(appSettings.translate(cat)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _showCategoryDialog(context, editIndex: idx, currentName: cat, currentIconKey: iconOpt.key),
                            ),
                            if (appSettings.categories.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => appSettings.removeCategory(idx),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showCategoryDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showCategoryDialog(BuildContext context, {int? editIndex, String? currentName, String? currentIconKey}) {
    final ctrl = TextEditingController(text: currentName ?? '');
    String selectedIconKey = currentIconKey ?? 'others';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(currentName == null ? 'Add Category' : 'Edit Category'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(labelText: 'Category Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 14),
                const Text('Select Icon', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kCategoryIconOptions.map((opt) {
                    final isSelected = selectedIconKey == opt.key;
                    return InkWell(
                      onTap: () => setDialogState(() => selectedIconKey = opt.key),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? opt.color.withValues(alpha: 0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? opt.color : Colors.grey.withValues(alpha: 0.3),
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Icon(opt.icon, color: opt.color, size: 22),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                if (ctrl.text.trim().isNotEmpty) {
                  if (editIndex != null) {
                    appSettings.updateCategory(editIndex, ctrl.text.trim(), iconKey: selectedIconKey);
                  } else {
                    appSettings.addCategory(ctrl.text.trim(), iconKey: selectedIconKey);
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});
  static const String sKey = 'accounts_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Accounts')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortAccounts(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Name: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Name: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Balance: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Balance: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showAccountDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.accounts),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.accounts.length,
                  itemBuilder: (context, idx) {
                    final acc = appSettings.accounts[idx];
                    final accBalance = appSettings.getAccountBalance(acc.name);
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.15),
                          child: Icon(
                            acc.type == 'Cash'
                                ? Icons.money
                                : (acc.type == 'Bank' ? Icons.account_balance : Icons.phone_android),
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(child: Text(appSettings.translate(acc.name), style: const TextStyle(fontWeight: FontWeight.bold))),
                            if (acc.isDefault)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text('Default', style: TextStyle(fontSize: 10, color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                        subtitle: Text('${appSettings.translate(acc.type)} • ${appSettings.localizeNumber(acc.details)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(accBalance, sKey, prefix: appSettings.currency),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: accBalance >= 0 ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                              ),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'default') {
                                  appSettings.setDefaultAccount(idx);
                                } else if (val == 'edit') {
                                  _showAccountDialog(context, editIndex: idx, existing: acc);
                                } else if (val == 'delete') {
                                  final removed = appSettings.removeAccount(idx);
                                  if (!removed) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(appSettings.language == 'Bangla'
                                            ? 'অন্তত একটি অ্যাকাউন্ট থাকতে হবে!'
                                            : 'At least one account is required!'),
                                      ),
                                    );
                                  }
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'default', child: Text('Set as Default')),
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showAccountDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showAccountDialog(BuildContext context, {int? editIndex, AccountModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final detailsCtrl = TextEditingController(text: existing?.details ?? '');
    String type = existing?.type ?? 'Cash';
    if (!['Cash', 'Bank', 'Mobile Banking'].contains(type)) type = 'Cash';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? appSettings.translate('Add Account') : appSettings.translate('Edit Account')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: appSettings.translate('Account Name'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: InputDecoration(labelText: appSettings.translate('Type'), border: const OutlineInputBorder()),
                  items: ['Cash', 'Bank', 'Mobile Banking']
                      .map((t) => DropdownMenuItem(value: t, child: Text(appSettings.translate(t))))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: detailsCtrl,
                  decoration: InputDecoration(
                    labelText: appSettings.translate('Details / Account Number'),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  if (editIndex != null) {
                    appSettings.updateAccount(editIndex, nameCtrl.text.trim(), type, detailsCtrl.text.trim());
                  } else {
                    appSettings.addAccount(nameCtrl.text.trim(), type, detailsCtrl.text.trim());
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});
  static const String sKey = 'budget_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Budget')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortBudgets(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Category: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Category: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showBudgetDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.budget),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.budgets.length,
                  itemBuilder: (context, idx) {
                    final b = appSettings.budgets[idx];
                    double spent = 0;
                    for (var t in appSettings.transactions) {
                      if (t.type == 'Expense' && t.category == b.category) spent += t.amount;
                    }
                    double pct = b.amount > 0 ? (spent / b.amount).clamp(0.0, 1.0) : 0.0;
                    final iconOpt = resolveCategoryIcon(b.category, customKey: appSettings.categoryIconMap[b.category]);

                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(iconOpt.icon, size: 18, color: iconOpt.color),
                                    const SizedBox(width: 8),
                                    Text(appSettings.translate(b.category), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      appSettings.formatAmount(b.amount, sKey, prefix: appSettings.currency),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (val) {
                                        if (val == 'edit') {
                                          _showBudgetDialog(context, editIndex: idx, existing: b);
                                        } else if (val == 'delete') {
                                          appSettings.removeBudget(idx);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: pct,
                              color: pct > 0.85 ? Colors.red : const Color(0xFF10B981),
                              backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${appSettings.translate('Spent:')} ${appSettings.formatAmount(spent, sKey, prefix: appSettings.currency)} / ${appSettings.formatAmount(b.amount, sKey, prefix: appSettings.currency)}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showBudgetDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showBudgetDialog(BuildContext context, {int? editIndex, BudgetModel? existing}) {
    String selectedCat = existing?.category ?? appSettings.categories.first;
    if (!appSettings.categories.contains(selectedCat) && appSettings.categories.isNotEmpty) {
      selectedCat = appSettings.categories.first;
    }
    final amtCtrl = TextEditingController(text: existing != null ? existing.amount.toString() : '');
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Budget' : 'Edit Budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCat,
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                items: appSettings.categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(appSettings.translate(c))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedCat = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
            ElevatedButton(
              onPressed: () {
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
                if (amt > 0) {
                  if (editIndex != null) {
                    appSettings.updateBudget(editIndex, selectedCat, amt);
                  } else {
                    appSettings.addBudget(selectedCat, amt);
                  }
                  Navigator.pop(ctx);
                }
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }
}

class ReminderScreen extends StatelessWidget {
  const ReminderScreen({super.key});
  static const String sKey = 'reminder_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Reminder')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortReminders(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Title: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Title: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showReminderDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.reminders),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.reminders.length,
                  itemBuilder: (context, idx) {
                    final r = appSettings.reminders[idx];
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFF59E0B),
                          child: Icon(Icons.alarm, color: Colors.white),
                        ),
                        title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Day ${appSettings.localizeNumber(r.dueDate)} of every month'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(r.amount, sKey, prefix: appSettings.currency),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'edit') {
                                  _showReminderDialog(context, editIndex: idx, existing: r);
                                } else if (val == 'delete') {
                                  appSettings.removeReminder(idx);
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showReminderDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showReminderDialog(BuildContext context, {int? editIndex, ReminderModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amtCtrl = TextEditingController(text: existing != null ? existing.amount.toString() : '');
    final dayCtrl = TextEditingController(text: existing?.dueDate ?? '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Reminder' : 'Edit Reminder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(controller: dayCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Day (1-31)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
              if (titleCtrl.text.trim().isNotEmpty) {
                if (editIndex != null) {
                  appSettings.updateReminder(editIndex, titleCtrl.text.trim(), amt, dayCtrl.text.trim());
                } else {
                  appSettings.addReminder(titleCtrl.text.trim(), amt, dayCtrl.text.trim());
                }
                Navigator.pop(ctx);
              }
            },
            child: Text(appSettings.translate('Save')),
          ),
        ],
      ),
    );
  }
}

class RepeatScreen extends StatelessWidget {
  const RepeatScreen({super.key});
  static const String sKey = 'repeat_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Repeat')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortRepeated(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Title: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Title: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showRepeatDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.repeated),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.repeatedTransactions.length,
                  itemBuilder: (context, idx) {
                    final r = appSettings.repeatedTransactions[idx];
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF8B5CF6),
                          child: Icon(Icons.repeat, color: Colors.white),
                        ),
                        title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Monthly on day ${appSettings.localizeNumber(r.frequency)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(r.amount, sKey, prefix: appSettings.currency),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'edit') {
                                  _showRepeatDialog(context, editIndex: idx, existing: r);
                                } else if (val == 'delete') {
                                  appSettings.removeRepeatedTransaction(idx);
                                }
                              },
                              itemBuilder: (ctx) => [
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showRepeatDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showRepeatDialog(BuildContext context, {int? editIndex, RepeatedTransactionModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final amtCtrl = TextEditingController(text: existing != null ? existing.amount.toString() : '');
    final dayCtrl = TextEditingController(text: existing?.frequency ?? '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Repeated Transaction' : 'Edit Repeated Transaction'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(controller: dayCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Day of month (1-31)', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
              if (titleCtrl.text.trim().isNotEmpty) {
                if (editIndex != null) {
                  appSettings.updateRepeatedTransaction(editIndex, titleCtrl.text.trim(), amt, dayCtrl.text.trim());
                } else {
                  appSettings.addRepeatedTransaction(titleCtrl.text.trim(), amt, dayCtrl.text.trim());
                }
                Navigator.pop(ctx);
              }
            },
            child: Text(appSettings.translate('Save')),
          ),
        ],
      ),
    );
  }
}

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});
  static const String sKey = 'savings_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Savings')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortSavings(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Title: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Title: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Target: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Target: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showSavingsDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.savings),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.savingsList.length,
                  itemBuilder: (context, idx) {
                    final s = appSettings.savingsList[idx];
                    double pct = s.targetAmount > 0 ? (s.currentAmount / s.targetAmount).clamp(0.0, 1.0) : 0.0;
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(s.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      appSettings.formatAmount(s.targetAmount, sKey, prefix: appSettings.currency),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (val) {
                                        if (val == 'edit') {
                                          _showSavingsDialog(context, editIndex: idx, existing: s);
                                        } else if (val == 'delete') {
                                          appSettings.removeSavings(idx);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: pct,
                              color: const Color(0xFF10B981),
                              backgroundColor: isDark ? Colors.white12 : Colors.grey.shade200,
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Saved: ${appSettings.formatAmount(s.currentAmount, sKey, prefix: appSettings.currency)} / ${appSettings.formatAmount(s.targetAmount, sKey, prefix: appSettings.currency)}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showSavingsDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showSavingsDialog(BuildContext context, {int? editIndex, SavingsModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final targetCtrl = TextEditingController(text: existing != null ? existing.targetAmount.toString() : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Savings Goal' : 'Edit Savings Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Goal Title', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: targetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target Amount', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
          ElevatedButton(
            onPressed: () {
              final target = double.tryParse(targetCtrl.text.trim()) ?? 0.0;
              if (titleCtrl.text.trim().isNotEmpty && target > 0) {
                if (editIndex != null) {
                  appSettings.updateSavings(editIndex, titleCtrl.text.trim(), target);
                } else {
                  appSettings.addSavings(titleCtrl.text.trim(), target);
                }
                Navigator.pop(ctx);
              }
            },
            child: Text(appSettings.translate('Save')),
          ),
        ],
      ),
    );
  }
}

class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key});
  static const String sKey = 'shopping_screen';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        final isHidden = appSettings.isScreenHidden(sKey);
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.translate('Shopping')),
            actions: [
              IconButton(
                icon: Icon(isHidden ? Icons.visibility_off : Icons.visibility),
                tooltip: isHidden ? 'Show Amounts' : 'Hide Amounts',
                onPressed: () => appSettings.toggleScreenHide(sKey),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (val) => appSettings.sortShopping(val),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'A-Z', child: Text('Name: A-Z')),
                  const PopupMenuItem(value: 'Z-A', child: Text('Name: Z-A')),
                  const PopupMenuItem(value: 'Large-Small', child: Text('Amount: High-Low')),
                  const PopupMenuItem(value: 'Small-Large', child: Text('Amount: Low-High')),
                ],
              ),
              IconButton(icon: const Icon(Icons.add), onPressed: () => _showShoppingDialog(context)),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: ReportActionBar(kind: ReportKind.shopping),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: appSettings.shoppingList.length,
                  itemBuilder: (context, idx) {
                    final item = appSettings.shoppingList[idx];
                    return Card(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      child: CheckboxListTile(
                        value: item.isChecked,
                        activeColor: const Color(0xFF10B981),
                        title: Text(
                          item.name,
                          style: TextStyle(decoration: item.isChecked ? TextDecoration.lineThrough : null),
                        ),
                        subtitle: Text(appSettings.formatAmount(item.amount, sKey, prefix: appSettings.currency)),
                        secondary: PopupMenuButton<String>(
                          onSelected: (val) {
                            if (val == 'edit') {
                              _showShoppingDialog(context, editIndex: idx, existing: item);
                            } else if (val == 'delete') {
                              appSettings.removeShoppingItem(idx);
                            }
                          },
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            const PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                        onChanged: (_) => appSettings.toggleShoppingCheck(idx),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF10B981),
            onPressed: () => _showShoppingDialog(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }

  void _showShoppingDialog(BuildContext context, {int? editIndex, ShoppingItem? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amtCtrl = TextEditingController(text: existing != null ? existing.amount.toString() : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add Shopping Item' : 'Edit Shopping Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Item Name', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
              if (nameCtrl.text.trim().isNotEmpty) {
                if (editIndex != null) {
                  appSettings.updateShoppingItem(editIndex, nameCtrl.text.trim(), amt);
                } else {
                  appSettings.addShoppingItem(nameCtrl.text.trim(), amt);
                }
                Navigator.pop(ctx);
              }
            },
            child: Text(appSettings.translate('Save')),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(title: Text(appSettings.translate('Settings'))),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                leading: const Icon(Icons.attach_money, color: Color(0xFF10B981)),
                title: Text(appSettings.language == 'Bangla' ? 'কারেন্সি / মুদ্রা' : 'Currency'),
                subtitle: Text(appSettings.currency),
                onTap: () {
                  appSettings.setCurrency(appSettings.currency == '৳' ? '\$' : '৳');
                },
              ),
              ListTile(
                leading: const Icon(Icons.lock, color: Color(0xFF10B981)),
                title: Text(appSettings.translate('Privacy & Security')),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacySecurityScreen())),
              ),
              ListTile(
                leading: const Icon(Icons.notifications, color: Color(0xFF10B981)),
                title: Text(appSettings.translate('Notification Settings')),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen())),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ----------------- Shared Add / Edit Transaction Modal -----------------
void showAddTransactionModal(BuildContext context, {TransactionItem? existingTxn}) {
  final descCtrl = TextEditingController(text: existingTxn?.description ?? '');
  final amountCtrl = TextEditingController(text: existingTxn != null ? existingTxn.amount.toString() : '');
  String txnType = existingTxn?.type ?? 'Expense';
  String selectedCat = existingTxn?.category ?? appSettings.categories.first;
  if (!appSettings.categories.contains(selectedCat) && appSettings.categories.isNotEmpty) {
    selectedCat = appSettings.categories.first;
  }
  String selectedAcc = existingTxn?.account ?? appSettings.defaultAccountName;
  if (!appSettings.accounts.any((a) => a.name == selectedAcc) && appSettings.accounts.isNotEmpty) {
    selectedAcc = appSettings.accounts.first.name;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existingTxn == null
                    ? appSettings.translate('Add New Transaction')
                    : appSettings.translate('Edit Transaction'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(appSettings.translate('Cash In'))),
                      selected: txnType == 'Income',
                      selectedColor: const Color(0xFF10B981),
                      labelStyle: TextStyle(color: txnType == 'Income' ? Colors.white : null),
                      onSelected: (_) => setModalState(() => txnType = 'Income'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ChoiceChip(
                      label: Center(child: Text(appSettings.translate('Cash Out'))),
                      selected: txnType == 'Expense',
                      selectedColor: const Color(0xFFEF4444),
                      labelStyle: TextStyle(color: txnType == 'Expense' ? Colors.white : null),
                      onSelected: (_) => setModalState(() => txnType = 'Expense'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: descCtrl,
                decoration: InputDecoration(
                  labelText: appSettings.translate('Description'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: appSettings.translate('Amount'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCat,
                decoration: InputDecoration(labelText: appSettings.translate('Categories'), border: const OutlineInputBorder()),
                items: appSettings.categories.map((c) {
                  final iconOpt = resolveCategoryIcon(c, customKey: appSettings.categoryIconMap[c]);
                  return DropdownMenuItem(
                    value: c,
                    child: Row(
                      children: [
                        Icon(iconOpt.icon, size: 18, color: iconOpt.color),
                        const SizedBox(width: 8),
                        Text(appSettings.translate(c)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedCat = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedAcc,
                decoration: InputDecoration(labelText: appSettings.translate('Accounts'), border: const OutlineInputBorder()),
                items: appSettings.accounts
                    .map((a) => DropdownMenuItem(value: a.name, child: Text(appSettings.translate(a.name))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedAcc = v);
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    backgroundColor: txnType == 'Income' ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                  ),
                  onPressed: () {
                    final amt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
                    if (amt > 0) {
                      if (existingTxn != null) {
                        appSettings.updateTransactionById(
                          existingTxn.id,
                          TransactionItem(
                            id: existingTxn.id,
                            type: txnType,
                            account: selectedAcc,
                            category: selectedCat,
                            amount: amt,
                            description: descCtrl.text.trim(),
                            date: existingTxn.date,
                            linkedLoanId: existingTxn.linkedLoanId,
                          ),
                        );
                      } else {
                        appSettings.addTransaction(
                          TransactionItem(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            type: txnType,
                            account: selectedAcc,
                            category: selectedCat,
                            amount: amt,
                            description: descCtrl.text.trim(),
                            date: DateTime.now(),
                          ),
                        );
                      }
                      Navigator.pop(ctx);
                    }
                  },
                  child: Text(appSettings.translate('Save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}