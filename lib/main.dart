import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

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

// ----------------- State Management with Persistent Storage -----------------
class AppSettingsNotifier extends ChangeNotifier {
  late SharedPreferences _prefs;

  ThemeMode _themeMode = ThemeMode.dark;
  String _language = 'English';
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
    if (isScreenHidden(screenKey)) return '******';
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

  List<RepeatedTransactionModel> repeatedTransactions = [
    RepeatedTransactionModel(title: 'House Rent', amount: 8000, frequency: '1'),
    RepeatedTransactionModel(title: 'WiFi Bill', amount: 1000, frequency: '10'),
  ];

  List<ReminderModel> reminders = [
    ReminderModel(title: 'Electricity Bill', amount: 1200, dueDate: '15'),
  ];

  String get defaultAccountName =>
      accounts.firstWhere((acc) => acc.isDefault, orElse: () => accounts.first).name;

  Future<void> initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    appPin = _prefs.getString('appPin') ?? '1234';
    _language = _prefs.getString('language') ?? 'English';
    currency = _prefs.getString('currency') ?? '৳';
    monthlyBudget = _prefs.getDouble('monthlyBudget') ?? 15000.0;

    String themeStr = _prefs.getString('themeMode') ?? 'dark';
    if (themeStr == 'light') {
      _themeMode = ThemeMode.light;
    } else if (themeStr == 'system') {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.dark;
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
    useNoneLock = _prefs.getBool('useNoneLock') ?? (!usePinLock && !usePatternLock && !useFaceLock && !useFingerprint);

    dailyReminder = _prefs.getBool('dailyReminder') ?? true;
    budgetAlert = _prefs.getBool('budgetAlert') ?? true;
    loanAlert = _prefs.getBool('loanAlert') ?? true;
    notificationSound = _prefs.getString('notificationSound') ?? 'Default';

    final savedCats = _prefs.getStringList('categories');
    if (savedCats != null && savedCats.isNotEmpty) {
      categories = savedCats;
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
    await _prefs.setString('language', _language);
    await _prefs.setString('currency', currency);
    await _prefs.setDouble('monthlyBudget', monthlyBudget);
    await _prefs.setString(
      'themeMode',
      _themeMode == ThemeMode.light
          ? 'light'
          : (_themeMode == ThemeMode.system ? 'system' : 'dark'),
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
    await _prefs.setString('transactions', jsonEncode(transactions.map((e) => e.toJson()).toList()));
    await _prefs.setString('loans', jsonEncode(loans.map((e) => e.toJson()).toList()));
    await _prefs.setString('accounts', jsonEncode(accounts.map((e) => e.toJson()).toList()));
    await _prefs.setString('budgets', jsonEncode(budgets.map((e) => e.toJson()).toList()));
    await _prefs.setString('savingsList', jsonEncode(savingsList.map((e) => e.toJson()).toList()));
    await _prefs.setString('shoppingList', jsonEncode(shoppingList.map((e) => e.toJson()).toList()));
    await _prefs.setString('repeatedTransactions', jsonEncode(repeatedTransactions.map((e) => e.toJson()).toList()));
    await _prefs.setString('reminders', jsonEncode(reminders.map((e) => e.toJson()).toList()));
  }

  ThemeMode get themeMode => _themeMode;
  String get language => _language;

  String localizeNumber(dynamic number) {
    String str = number.toString();
    if (_language != 'Bangla') return str;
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
    if (_language == 'Bangla') return banMonths[monthIndex - 1];
    if (_language == 'Arabic') return arbMonths[monthIndex - 1];
    return engMonths[monthIndex - 1];
  }

  String getAppTitle() {
    if (_language == 'Bangla') return 'হিসাবের খাতা';
    if (_language == 'Arabic') return 'دفتر الحسابات';
    return 'Account Book';
  }

  String translate(String key) {
    if (_language == 'Bangla') {
      switch (key) {
        case 'Account Book': return 'হিসাবের খাতা';
        case 'Dashboard Analytics': return 'ড্যাশবোর্ড অ্যানালিটিক্স';
        case 'Categories': return 'ক্যাটাগরি সমূহ';
        case 'Accounts': return 'অ্যাকাউন্ট সমূহ';
        case 'Theme': return 'থিম';
        case 'Language': return 'ভাষা';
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
    } else if (_language == 'Arabic') {
      switch (key) {
        case 'Account Book': return 'دفتر الحسابات';
        case 'Dashboard Analytics': return 'تحليلات لوحة القيادة';
        case 'Categories': return 'الفئات';
        case 'Accounts': return 'الحسابات';
        case 'Theme': return 'المظهر';
        case 'Language': return 'اللغة';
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

  void setLanguage(String lang) {
    _language = lang;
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

  void addCategory(String cat) {
    if (cat.isNotEmpty && !categories.contains(cat)) {
      categories.add(cat);
      _saveToPrefs();
      notifyListeners();
    }
  }

  void updateCategory(int index, String newCat) {
    if (newCat.isNotEmpty) {
      categories[index] = newCat;
      _saveToPrefs();
      notifyListeners();
    }
  }

  void removeCategory(int index) {
    if (categories.length > 1) {
      categories.removeAt(index);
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
            dialogTheme: const DialogTheme(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
            bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.white),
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
            dialogTheme: const DialogTheme(backgroundColor: Color(0xFF1E293B), surfaceTintColor: Color(0xFF1E293B)),
            bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Color(0xFF1E293B), surfaceTintColor: Color(0xFF1E293B)),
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

// ----------------- Unified Colorful Report Preview & Identical PDF Export -----------------
const MethodChannel _fileChannel = MethodChannel('com.accountbook/open_file');
const MethodChannel _printChannel = MethodChannel('com.accountbook/print');

typedef SummaryCardEntry = Map<String, String>;

class _ReportBreakdownItem {
  final String label;
  final double amount;
  final double ratio;
  final Color color;

  const _ReportBreakdownItem({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
  });
}

class _PageReportData {
  final String title;
  final String subtitle;
  final String periodText;
  final String sectionTitle;
  final List<SummaryCardEntry> summaryCards;
  final List<_ReportBreakdownItem> breakdownItems;
  final List<String> headers;
  final List<List<String>> rows;
  final String filePrefix;

  _PageReportData({
    required this.title,
    required this.subtitle,
    required this.periodText,
    required this.sectionTitle,
    required this.summaryCards,
    required this.breakdownItems,
    required this.headers,
    required this.rows,
    required this.filePrefix,
  });
}

_PageReportData _buildPageReportData(ReportKind kind) {
  final curr = appSettings.currency;
  String fmtAmt(double v) => '$curr ${appSettings.localizeNumber(v.toStringAsFixed(2))}';
  final now = DateTime.now();
  final periodLabel = '${appSettings.getLocalizedMonth(now.month)} ${appSettings.localizeNumber(now.year)}';

  switch (kind) {
    case ReportKind.loan:
      final given = appSettings.getTotalGiven();
      final taken = appSettings.getTotalTaken();
      final net = appSettings.getLoanCurrentBalance();
      final totalLoanVol = (given + taken) > 0 ? (given + taken) : 1.0;
      return _PageReportData(
        title: appSettings.translate('Loan & Debt'),
        subtitle: 'Loan & Debt Ledger Statement',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Loan List'),
        filePrefix: 'Loan_Report',
        summaryCards: [
          {
            'label': appSettings.translate('Total Loan Given'),
            'value': fmtAmt(given),
            'tone': 'green',
          },
          {
            'label': appSettings.translate('Total Loan Taken'),
            'value': fmtAmt(taken),
            'tone': 'red',
          },
          {
            'label': appSettings.translate('Net Loan Balance'),
            'value': fmtAmt(net),
            'tone': 'blue',
          },
        ],
        breakdownItems: [
          _ReportBreakdownItem(
            label: appSettings.translate('Given'),
            amount: given,
            ratio: (given / totalLoanVol).clamp(0.0, 1.0),
            color: const Color(0xFF16A34A),
          ),
          _ReportBreakdownItem(
            label: appSettings.translate('Taken'),
            amount: taken,
            ratio: (taken / totalLoanVol).clamp(0.0, 1.0),
            color: const Color(0xFFDC2626),
          ),
        ],
        headers: ['S.No', 'Person Name', 'Type', 'Account', 'Amount', 'Date'],
        rows: List.generate(appSettings.loans.length, (i) {
          final l = appSettings.loans[i];
          return [
            appSettings.localizeNumber(i + 1),
            l.personName,
            l.type == 'Given' ? 'Given' : 'Taken',
            l.account,
            fmtAmt(l.amount),
            appSettings.formatDateOnly(l.date),
          ];
        }),
      );

    case ReportKind.transactions:
      final txns = appSettings.transactions;
      double totalIn = 0;
      double totalOut = 0;
      for (final t in txns) {
        if (t.type == 'Income') {
          totalIn += t.amount;
        } else {
          totalOut += t.amount;
        }
      }
      final flowSum = (totalIn + totalOut) > 0 ? (totalIn + totalOut) : 1.0;
      return _PageReportData(
        title: appSettings.translate('All Transactions'),
        subtitle: 'Complete Transaction History',
        periodText: periodLabel,
        sectionTitle: 'Complete Transaction History',
        filePrefix: 'Transactions_Report',
        summaryCards: [
          {'label': appSettings.translate('Total Income'), 'value': fmtAmt(totalIn), 'tone': 'green'},
          {'label': appSettings.translate('Total Expense'), 'value': fmtAmt(totalOut), 'tone': 'red'},
          {'label': appSettings.translate('Current Balance'), 'value': fmtAmt(totalIn - totalOut), 'tone': 'blue'},
        ],
        breakdownItems: [
          _ReportBreakdownItem(
            label: '${appSettings.translate('Income')} (${((totalIn / flowSum) * 100).toStringAsFixed(1)}%)',
            amount: totalIn,
            ratio: (totalIn / flowSum).clamp(0.0, 1.0),
            color: const Color(0xFF16A34A),
          ),
          _ReportBreakdownItem(
            label: '${appSettings.translate('Expense')} (${((totalOut / flowSum) * 100).toStringAsFixed(1)}%)',
            amount: totalOut,
            ratio: (totalOut / flowSum).clamp(0.0, 1.0),
            color: const Color(0xFFDC2626),
          ),
        ],
        headers: ['S.No', 'Date', 'Type', 'Category', 'Amount', 'Account / Note'],
        rows: List.generate(txns.length, (i) {
          final t = txns[i];
          final noteText = t.description.isEmpty ? t.account : '${t.account} • ${t.description}';
          return [
            appSettings.localizeNumber(i + 1),
            appSettings.formatDateOnly(t.date),
            t.type,
            appSettings.translate(t.category),
            fmtAmt(t.amount),
            noteText,
          ];
        }),
      );

    case ReportKind.statement:
      final txns = appSettings.getFilteredTransactions();
      final income = appSettings.getTotalIncome();
      final expense = appSettings.getTotalExpense();
      final balance = appSettings.getCurrentBalance();
      final savingsRate = income > 0 ? (((income - expense) / income) * 100).clamp(-999, 100) : 0.0;
      final totalFlow = (income + expense) > 0 ? (income + expense) : 1.0;

      final Map<String, double> catMap = {};
      for (final t in txns) {
        if (t.type == 'Expense') {
          catMap[t.category] = (catMap[t.category] ?? 0.0) + t.amount;
        }
      }
      final sortedCats = catMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final maxCatAmt = sortedCats.isNotEmpty ? sortedCats.first.value : 1.0;

      return _PageReportData(
        title: appSettings.getAppTitle(),
        subtitle: 'Financial Report & Account Statement',
        periodText: periodLabel,
        sectionTitle: 'Complete Transaction History',
        filePrefix: 'Account_Statement',
        summaryCards: [
          {'label': appSettings.translate('Total Income'), 'value': fmtAmt(income), 'tone': 'green'},
          {'label': appSettings.translate('Total Expense'), 'value': fmtAmt(expense), 'tone': 'red'},
          {'label': appSettings.translate('Current Balance'), 'value': fmtAmt(balance), 'tone': 'blue'},
          {
            'label': 'Net Rate',
            'value': '${appSettings.localizeNumber(savingsRate.toStringAsFixed(1))}%',
            'tone': 'purple',
          },
        ],
        breakdownItems: sortedCats.isNotEmpty
            ? sortedCats
                .take(4)
                .map((e) => _ReportBreakdownItem(
                      label: appSettings.translate(e.key),
                      amount: e.value,
                      ratio: (e.value / (maxCatAmt > 0 ? maxCatAmt : 1.0)).clamp(0.0, 1.0),
                      color: const Color(0xFFDC2626),
                    ))
                .toList()
            : [
                _ReportBreakdownItem(
                  label: appSettings.translate('Income'),
                  amount: income,
                  ratio: (income / totalFlow).clamp(0.0, 1.0),
                  color: const Color(0xFF16A34A),
                ),
                _ReportBreakdownItem(
                  label: appSettings.translate('Expense'),
                  amount: expense,
                  ratio: (expense / totalFlow).clamp(0.0, 1.0),
                  color: const Color(0xFFDC2626),
                ),
              ],
        headers: ['S.No', 'Date', 'Type', 'Category', 'Amount', 'Note'],
        rows: List.generate(txns.length, (i) {
          final t = txns[i];
          return [
            appSettings.localizeNumber(i + 1),
            appSettings.formatDateOnly(t.date),
            t.type,
            appSettings.translate(t.category),
            fmtAmt(t.amount),
            t.description.isEmpty ? t.account : t.description,
          ];
        }),
      );

    case ReportKind.accounts:
      return _PageReportData(
        title: appSettings.translate('Accounts'),
        subtitle: 'Accounts Balance Overview',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Accounts'),
        filePrefix: 'Accounts_Report',
        summaryCards: [
          {
            'label': appSettings.translate('Current Balance'),
            'value': fmtAmt(appSettings.getCurrentBalance()),
            'tone': 'green',
          },
          {
            'label': 'Total Accounts',
            'value': appSettings.localizeNumber(appSettings.accounts.length),
            'tone': 'blue',
          },
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Account Name', 'Type', 'Details', 'Balance'],
        rows: List.generate(appSettings.accounts.length, (i) {
          final a = appSettings.accounts[i];
          return [
            appSettings.localizeNumber(i + 1),
            appSettings.translate(a.name),
            appSettings.translate(a.type),
            a.details,
            fmtAmt(appSettings.getAccountBalance(a.name)),
          ];
        }),
      );

    case ReportKind.budget:
      final totalBudget = appSettings.budgets.fold<double>(0, (sum, b) => sum + b.amount);
      return _PageReportData(
        title: appSettings.translate('Budget'),
        subtitle: 'Category Budget Allocation',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Budget'),
        filePrefix: 'Budget_Report',
        summaryCards: [
          {'label': 'Total Budget', 'value': fmtAmt(totalBudget), 'tone': 'blue'},
          {'label': appSettings.translate('Total Expense'), 'value': fmtAmt(appSettings.getTotalExpense()), 'tone': 'red'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Category', 'Budget Amount'],
        rows: List.generate(appSettings.budgets.length, (i) {
          final b = appSettings.budgets[i];
          return [appSettings.localizeNumber(i + 1), appSettings.translate(b.category), fmtAmt(b.amount)];
        }),
      );

    case ReportKind.categories:
      return _PageReportData(
        title: appSettings.translate('Categories'),
        subtitle: 'Expense & Income Categories',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Categories'),
        filePrefix: 'Categories_Report',
        summaryCards: [
          {'label': 'Total Categories', 'value': appSettings.localizeNumber(appSettings.categories.length), 'tone': 'blue'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Category Name'],
        rows: List.generate(
          appSettings.categories.length,
          (i) => [appSettings.localizeNumber(i + 1), appSettings.translate(appSettings.categories[i])],
        ),
      );

    case ReportKind.shopping:
      final totalShop = appSettings.shoppingList.fold<double>(0, (sum, s) => sum + s.amount);
      return _PageReportData(
        title: appSettings.translate('Shopping'),
        subtitle: 'Shopping List & Estimated Cost',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Shopping'),
        filePrefix: 'Shopping_Report',
        summaryCards: [
          {'label': 'Estimated Total', 'value': fmtAmt(totalShop), 'tone': 'blue'},
          {'label': 'Items Count', 'value': appSettings.localizeNumber(appSettings.shoppingList.length), 'tone': 'green'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Item Name', 'Amount', 'Status'],
        rows: List.generate(appSettings.shoppingList.length, (i) {
          final s = appSettings.shoppingList[i];
          return [
            appSettings.localizeNumber(i + 1),
            s.name,
            fmtAmt(s.amount),
            s.isChecked ? 'Done' : 'Pending',
          ];
        }),
      );

    case ReportKind.reminders:
      final totalRem = appSettings.reminders.fold<double>(0, (sum, r) => sum + r.amount);
      return _PageReportData(
        title: appSettings.translate('Reminder'),
        subtitle: 'Upcoming Bill Reminders',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Reminder'),
        filePrefix: 'Reminders_Report',
        summaryCards: [
          {'label': 'Total Due', 'value': fmtAmt(totalRem), 'tone': 'red'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Title', 'Amount', 'Due Day'],
        rows: List.generate(appSettings.reminders.length, (i) {
          final r = appSettings.reminders[i];
          return [
            appSettings.localizeNumber(i + 1),
            r.title,
            fmtAmt(r.amount),
            'Day ${appSettings.localizeNumber(r.dueDate)}',
          ];
        }),
      );

    case ReportKind.repeated:
      final totalRep = appSettings.repeatedTransactions.fold<double>(0, (sum, r) => sum + r.amount);
      return _PageReportData(
        title: appSettings.translate('Repeat'),
        subtitle: 'Recurring Monthly Entries',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Repeat'),
        filePrefix: 'Repeated_Report',
        summaryCards: [
          {'label': 'Monthly Recurring', 'value': fmtAmt(totalRep), 'tone': 'blue'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Title', 'Amount', 'Day'],
        rows: List.generate(appSettings.repeatedTransactions.length, (i) {
          final r = appSettings.repeatedTransactions[i];
          return [
            appSettings.localizeNumber(i + 1),
            r.title,
            fmtAmt(r.amount),
            'Day ${appSettings.localizeNumber(r.frequency)}',
          ];
        }),
      );

    case ReportKind.savings:
      final totalSaved = appSettings.savingsList.fold<double>(0, (sum, s) => sum + s.currentAmount);
      final totalTarget = appSettings.savingsList.fold<double>(0, (sum, s) => sum + s.targetAmount);
      return _PageReportData(
        title: appSettings.translate('Savings'),
        subtitle: 'Savings Goals Summary',
        periodText: periodLabel,
        sectionTitle: appSettings.translate('Savings'),
        filePrefix: 'Savings_Report',
        summaryCards: [
          {'label': 'Total Saved', 'value': fmtAmt(totalSaved), 'tone': 'green'},
          {'label': 'Total Target', 'value': fmtAmt(totalTarget), 'tone': 'blue'},
        ],
        breakdownItems: const [],
        headers: ['S.No', 'Goal Title', 'Saved', 'Target'],
        rows: List.generate(appSettings.savingsList.length, (i) {
          final s = appSettings.savingsList[i];
          return [
            appSettings.localizeNumber(i + 1),
            s.title,
            fmtAmt(s.currentAmount),
            fmtAmt(s.targetAmount),
          ];
        }),
      );
  }
}

Color _cardBgForTone(String? tone) {
  switch (tone) {
    case 'green':
      return const Color(0xFFF0FDF4);
    case 'red':
      return const Color(0xFFFEF2F2);
    case 'blue':
      return const Color(0xFFEFF6FF);
    case 'purple':
      return const Color(0xFFF8FAFC);
    default:
      return const Color(0xFFF8FAFC);
  }
}

Color _cardBorderForTone(String? tone) {
  switch (tone) {
    case 'green':
      return const Color(0xFF86EFAC);
    case 'red':
      return const Color(0xFFFCA5A5);
    case 'blue':
      return const Color(0xFF93C5FD);
    case 'purple':
      return const Color(0xFFCBD5E1);
    default:
      return const Color(0xFFCBD5E1);
  }
}

Color _cardValueColorForTone(String? tone) {
  switch (tone) {
    case 'green':
      return const Color(0xFF15803D);
    case 'red':
      return const Color(0xFFDC2626);
    case 'blue':
      return const Color(0xFF1D4ED8);
    case 'purple':
      return const Color(0xFF0F172A);
    default:
      return const Color(0xFF0F172A);
  }
}

Future<File> _saveReportFile({
  required String ext,
  required String content,
  required String prefix,
}) async {
  Directory targetDir = Directory('/storage/emulated/0/Download');
  if (!await targetDir.exists()) {
    targetDir = Directory.systemTemp;
  }

  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${targetDir.path}/${prefix}_$timestamp.$ext');
  await file.writeAsString(content, flush: true);
  return file;
}

String _buildPlainTextForPrint(_PageReportData data, String generatedAt) {
  final buf = StringBuffer();
  buf.writeln('${appSettings.getAppTitle()} - ${data.title}');
  buf.writeln('Holder: ${appSettings.profileName} | Generated: $generatedAt');
  for (final c in data.summaryCards) {
    buf.writeln('${c['label']}: ${c['value']}');
  }
  buf.writeln('----------------------------------------------------');
  buf.writeln(data.headers.join(' | '));
  for (final r in data.rows) {
    buf.writeln(r.join(' | '));
  }
  return buf.toString();
}

/// Renders the exact same visual A4 report layout onto an offscreen Canvas
/// and wraps it inside a standard A4 PDF (`595x842 pt`) so downloaded PDF
/// matches the colorful preview 1:1.
Future<Uint8List> _renderIdenticalReportPngBytes(_PageReportData data, String generatedAt) async {
  const double width = 1240;
  const double height = 1754;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, width, height));

  // Page background
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, width, height),
    ui.Paint()..color = const Color(0xFFFFFFFF),
  );

  // Top accent bar
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, width, 10),
    ui.Paint()..color = const Color(0xFF10B981),
  );

  void drawText(
    String text,
    double x,
    double y, {
    double fontSize = 22,
    FontWeight weight = FontWeight.w400,
    Color color = const Color(0xFF0F172A),
    double maxWidth = 800,
    TextAlign align = TextAlign.left,
  }) {
    final style = ui.TextStyle(
      color: color,
      fontSize: fontSize,
      fontWeight: weight,
    );
    final pb = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: align, maxLines: 2))
      ..pushStyle(style)
      ..addText(text);
    final para = pb.build()..layout(ui.ParagraphConstraints(width: maxWidth));
    canvas.drawParagraph(para, Offset(x, y));
  }

  // Brand badge + Title
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(const ui.Rect.fromLTWH(56, 36, 76, 76), const ui.Radius.circular(16)),
    ui.Paint()..color = const Color(0xFF10B981),
  );
  drawText('৳', 56, 46, fontSize: 42, weight: FontWeight.bold, color: Colors.white, maxWidth: 76, align: TextAlign.center);

  drawText(data.title, 148, 34, fontSize: 34, weight: FontWeight.bold, color: const Color(0xFF0F172A), maxWidth: 620);
  drawText(
    '${data.subtitle} • ${appSettings.profileName}',
    148,
    78,
    fontSize: 19,
    weight: FontWeight.w500,
    color: const Color(0xFF475569),
    maxWidth: 660,
  );

  // Right metadata
  drawText(
    'Generated On: $generatedAt',
    760,
    40,
    fontSize: 17,
    weight: FontWeight.w500,
    color: const Color(0xFF475569),
    maxWidth: 424,
    align: TextAlign.right,
  );
  drawText(
    'Report Period: ${data.periodText}',
    760,
    68,
    fontSize: 17,
    weight: FontWeight.w600,
    color: const Color(0xFF1E293B),
    maxWidth: 424,
    align: TextAlign.right,
  );

  // Divider
  canvas.drawLine(
    const Offset(56, 132),
    const Offset(width - 56, 132),
    ui.Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 2,
  );

  double cursorY = 156;

  // Summary cards (2 per row for crisp spacing)
  if (data.summaryCards.isNotEmpty) {
    const double gap = 20;
    const double cardW = (width - 112 - gap) / 2;
    const double cardH = 114;

    for (int i = 0; i < data.summaryCards.length; i += 2) {
      for (int col = 0; col < 2 && (i + col) < data.summaryCards.length; col++) {
        final card = data.summaryCards[i + col];
        final tone = card['tone'];
        final x = 56 + col * (cardW + gap);
        final rect = ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(x, cursorY, cardW, cardH),
          const ui.Radius.circular(14),
        );
        canvas.drawRRect(rect, ui.Paint()..color = _cardBgForTone(tone));
        canvas.drawRRect(
          rect,
          ui.Paint()
            ..color = _cardBorderForTone(tone)
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = 2,
        );

        drawText(
          card['label'] ?? '',
          x + 20,
          cursorY + 18,
          fontSize: 18,
          weight: FontWeight.w600,
          color: const Color(0xFF475569),
          maxWidth: cardW - 40,
        );
        drawText(
          card['value'] ?? '',
          x + 20,
          cursorY + 54,
          fontSize: 30,
          weight: FontWeight.bold,
          color: _cardValueColorForTone(tone),
          maxWidth: cardW - 40,
        );
      }
      cursorY += cardH + 16;
    }
    cursorY += 8;
  }

  // Breakdown bars
  if (data.breakdownItems.isNotEmpty) {
    drawText(
      'Summary Breakdown',
      56,
      cursorY,
      fontSize: 22,
      weight: FontWeight.bold,
      color: const Color(0xFF0F172A),
      maxWidth: 600,
    );
    cursorY += 38;

    const double barTotalW = width - 112;
    for (final item in data.breakdownItems) {
      drawText(item.label, 56, cursorY, fontSize: 18, weight: FontWeight.w600, color: const Color(0xFF334155), maxWidth: 680);
      drawText(
        '$curr ${appSettings.localizeNumber(item.amount.toStringAsFixed(2))}',
        56,
        cursorY,
        fontSize: 18,
        weight: FontWeight.bold,
        color: item.color,
        maxWidth: barTotalW,
        align: TextAlign.right,
      );
      cursorY += 28;

      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(56, cursorY, barTotalW, 14), const ui.Radius.circular(7)),
        ui.Paint()..color = const Color(0xFFE2E8F0),
      );
      final fillW = (barTotalW * item.ratio).clamp(8.0, barTotalW);
      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(56, cursorY, fillW, 14), const ui.Radius.circular(7)),
        ui.Paint()..color = item.color,
      );
      cursorY += 28;
    }
    cursorY += 10;
  }

  // Table Section Title
  drawText(
    data.sectionTitle,
    56,
    cursorY,
    fontSize: 23,
    weight: FontWeight.bold,
    color: const Color(0xFF0F172A),
    maxWidth: width - 112,
  );
  cursorY += 40;

  // Table layout
  const double tableW = width - 112;
  final int colCount = data.headers.length;
  final double colW = tableW / (colCount > 0 ? colCount : 1);
  const double headerH = 48;

  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(ui.Rect.fromLTWH(56, cursorY, tableW, headerH), const ui.Radius.circular(10)),
    ui.Paint()..color = const Color(0xFF1E293B),
  );
  for (int c = 0; c < colCount; c++) {
    drawText(
      data.headers[c],
      56 + c * colW + 12,
      cursorY + 12,
      fontSize: 17,
      weight: FontWeight.bold,
      color: Colors.white,
      maxWidth: colW - 20,
    );
  }
  cursorY += headerH;

  const double rowH = 46;
  final int maxRows = ((height - cursorY - 90) / rowH).floor().clamp(0, data.rows.length);

  for (int r = 0; r < maxRows; r++) {
    final row = data.rows[r];
    if (r % 2 == 1) {
      canvas.drawRect(
        ui.Rect.fromLTWH(56, cursorY, tableW, rowH),
        ui.Paint()..color = const Color(0xFFF8FAFC),
      );
    }
    canvas.drawLine(
      Offset(56, cursorY + rowH),
      Offset(56 + tableW, cursorY + rowH),
      ui.Paint()
        ..color = const Color(0xFFE2E8F0)
        ..strokeWidth = 1.2,
    );

    for (int c = 0; c < colCount && c < row.length; c++) {
      final cellText = row[c];
      Color cellColor = const Color(0xFF1E293B);
      FontWeight cellWeight = FontWeight.w500;

      if (cellText == 'Income' || cellText == 'Given' || cellText == 'Done') {
        cellColor = const Color(0xFF15803D);
        cellWeight = FontWeight.bold;
      } else if (cellText == 'Expense' || cellText == 'Taken' || cellText == 'Pending') {
        cellColor = const Color(0xFFDC2626);
        cellWeight = FontWeight.bold;
      }

      drawText(
        cellText,
        56 + c * colW + 12,
        cursorY + 12,
        fontSize: 16,
        weight: cellWeight,
        color: cellColor,
        maxWidth: colW - 20,
      );
    }
    cursorY += rowH;
  }

  // Footer
  canvas.drawLine(
    const Offset(56, height - 68),
    const Offset(width - 56, height - 68),
    ui.Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1.5,
  );
  drawText(
    '© ${now.year} ${appSettings.getAppTitle()} • ${appSettings.profileName}',
    56,
    height - 52,
    fontSize: 16,
    color: const Color(0xFF64748B),
    maxWidth: 700,
  );
  drawText(
    'Page 1 of 1',
    56,
    height - 52,
    fontSize: 16,
    weight: FontWeight.w600,
    color: const Color(0xFF64748B),
    maxWidth: width - 112,
    align: TextAlign.right,
  );

  final picture = recorder.endRecording();
  final img = await picture.toImage(width.toInt(), height.toInt());
  final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  picture.dispose();
  return byteData!.buffer.asUint8List();
}

Future<File> _saveRealPdfReport(_PageReportData data, String generatedAt) async {
  Directory targetDir = Directory('/storage/emulated/0/Download');
  if (!await targetDir.exists()) {
    targetDir = Directory.systemTemp;
  }

  final pngBytes = await _renderIdenticalReportPngBytes(data, generatedAt);
  const int pdfW = 595;
  const int pdfH = 842;

  final List<int> pdfBytes = <int>[];
  void addAscii(String s) => pdfBytes.addAll(latin1.encode(s));

  addAscii('%PDF-1.4\n');
  final List<int> offsets = <int>[0];

  void startObj(int id) {
    offsets.add(pdfBytes.length);
    addAscii('$id 0 obj\n');
  }

  startObj(1);
  addAscii('<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

  startObj(2);
  addAscii('<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n');

  startObj(3);
  addAscii(
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $pdfW $pdfH] '
    '/Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>\nendobj\n',
  );

  // Embed rendered PNG inside PDF XObject (FlateDecode image via Flutter decodeImageFromList)
  final codec = await ui.instantiateImageCodec(pngBytes);
  final frame = await codec.getNextFrame();
  final ui.Image uiImg = frame.image;
  final rawRgba = await uiImg.toByteData(format: ui.ImageByteFormat.rawRgba);
  final int imgW = uiImg.width;
  final int imgH = uiImg.height;
  final Uint8List rgba = rawRgba!.buffer.asUint8List();

  // Separate RGB and Alpha for crisp PDF rendering
  final Uint8List rgbBytes = Uint8List(imgW * imgH * 3);
  final Uint8List maskBytes = Uint8List(imgW * imgH);
  int rgbIdx = 0;
  int mIdx = 0;
  for (int i = 0; i < rgba.length; i += 4) {
    rgbBytes[rgbIdx++] = rgba[i];
    rgbBytes[rgbIdx++] = rgba[i + 1];
    rgbBytes[rgbIdx++] = rgba[i + 2];
    maskBytes[mIdx++] = rgba[i + 3];
  }
  final Uint8List compressedRgb = Uint8List.fromList(zlib.encode(rgbBytes));
  final Uint8List compressedMask = Uint8List.fromList(zlib.encode(maskBytes));
  uiImg.dispose();

  startObj(4);
  addAscii(
    '<< /Type /XObject /Subtype /Image /Width $imgW /Height $imgH '
    '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode '
    '/SMask 6 0 R /Length ${compressedRgb.length} >>\nstream\n',
  );
  pdfBytes.addAll(compressedRgb);
  addAscii('\nendstream\nendobj\n');

  final contentStream = 'q $pdfW 0 0 $pdfH 0 0 cm /Im0 Do Q\n';
  startObj(5);
  addAscii('<< /Length ${contentStream.length} >>\nstream\n$contentStream\nendstream\nendobj\n');

  startObj(6);
  addAscii(
    '<< /Type /XObject /Subtype /Image /Width $imgW /Height $imgH '
    '/ColorSpace /DeviceGray /BitsPerComponent 8 /Filter /FlateDecode '
    '/Length ${compressedMask.length} >>\nstream\n',
  );
  pdfBytes.addAll(compressedMask);
  addAscii('\nendstream\nendobj\n');

  final int xrefOffset = pdfBytes.length;
  addAscii('xref\n0 ${offsets.length}\n');
  addAscii('0000000000 65535 f \n');
  for (int i = 1; i < offsets.length; i++) {
    addAscii('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
  }
  addAscii('trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF');

  final timestamp = DateTime.now().millisecondsSinceEpoch;
  final file = File('${targetDir.path}/${data.filePrefix}_$timestamp.pdf');
  await file.writeAsBytes(pdfBytes, flush: true);
  return file;
}

String _csvCell(String v) {
  final clean = v.replaceAll('\r', ' ').replaceAll('\n', ' ').replaceAll('"', '""');
  return '"$clean"';
}

String _buildCsvReportForPage(_PageReportData data) {
  final buffer = StringBuffer();
  buffer.writeln(data.headers.map(_csvCell).join(','));
  for (final row in data.rows) {
    buffer.writeln(row.map(_csvCell).join(','));
  }
  if (data.summaryCards.isNotEmpty) {
    buffer.writeln('');
    for (final c in data.summaryCards) {
      buffer.writeln('${_csvCell(c['label'] ?? '')},${_csvCell(c['value'] ?? '')}');
    }
  }
  buffer.writeln('');
  buffer.writeln('Generated At,${_csvCell(appSettings.formatDateTimeDisplay(DateTime.now()))}');
  return buffer.toString();
}

Future<void> _openSavedFile(BuildContext context, File file) async {
  try {
    await _fileChannel.invokeMethod('openFile', {
      'path': file.path,
      'mimeType': file.path.endsWith('.pdf') ? 'application/pdf' : 'text/csv',
    });
  } catch (_) {
    if (!context.mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('File Location'),
        content: Text('Saved at:\n${file.path}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }
}

void _showDownloadPopupWithOpen(BuildContext context, File file, String label) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 7),
      behavior: SnackBarBehavior.floating,
      content: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$label saved',
              style: const TextStyle(fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              _openSavedFile(context, file);
            },
            child: Text(
              appSettings.translate('Open'),
              style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _triggerSystemPrint(BuildContext context, _PageReportData data, String generatedAt) async {
  try {
    final pdfFile = await _saveRealPdfReport(data, generatedAt);
    await _printChannel.invokeMethod('printPdf', {
      'path': pdfFile.path,
      'title': data.title,
      'text': _buildPlainTextForPrint(data, generatedAt),
    });
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Print service ready — connect native print handler if needed')),
    );
  }
}

Widget _buildSharedReportPaper(_PageReportData data, String generatedAt) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 12)],
    ),
    child: DefaultTextStyle(
      style: const TextStyle(color: Color(0xFF0F172A), fontSize: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  '৳',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    Text(
                      '${data.subtitle} • ${appSettings.profileName}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Generated: $generatedAt',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                  ),
                  Text(
                    'Period: ${data.periodText}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                  ),
                ],
              ),
            ],
          ),
          const Divider(thickness: 1.2, height: 20, color: Color(0xFFE2E8F0)),
          if (data.summaryCards.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: data.summaryCards.map((card) {
                final tone = card['tone'];
                return SizedBox(
                  width: 145,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _cardBgForTone(tone),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _cardBorderForTone(tone)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          card['label'] ?? '',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          card['value'] ?? '',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _cardValueColorForTone(tone),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
          if (data.breakdownItems.isNotEmpty) ...[
            const Text(
              'Summary Breakdown',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),
            ...data.breakdownItems.map((b) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(b.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                        Text(
                          '${appSettings.currency} ${appSettings.localizeNumber(b.amount.toStringAsFixed(2))}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: b.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: b.ratio,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFE2E8F0),
                        valueColor: AlwaysStoppedAnimation<Color>(b.color),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
          Text(
            data.sectionTitle,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              border: TableBorder.all(color: const Color(0xFFE2E8F0), width: 0.8),
              defaultColumnWidth: const IntrinsicColumnWidth(),
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xFF1E293B)),
                  children: data.headers
                      .map((h) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: Text(
                              h,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white),
                            ),
                          ))
                      .toList(),
                ),
                ...data.rows.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final row = entry.value;
                  return TableRow(
                    decoration: BoxDecoration(
                      color: idx.isOdd ? const Color(0xFFF8FAFC) : Colors.white,
                    ),
                    children: row.map((cell) {
                      Color cColor = const Color(0xFF1E293B);
                      FontWeight cWeight = FontWeight.normal;
                      if (cell == 'Income' || cell == 'Given' || cell == 'Done') {
                        cColor = const Color(0xFF15803D);
                        cWeight = FontWeight.bold;
                      } else if (cell == 'Expense' || cell == 'Taken' || cell == 'Pending') {
                        cColor = const Color(0xFFDC2626);
                        cWeight = FontWeight.bold;
                      }
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: Text(cell, style: TextStyle(fontSize: 11, color: cColor, fontWeight: cWeight)),
                      );
                    }).toList(),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '© ${DateTime.now().year} ${appSettings.getAppTitle()} • ${appSettings.profileName}',
                style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
              ),
              const Text(
                'Page 1 of 1',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void _openPageReportPreview(BuildContext context, ReportKind kind) {
  final data = _buildPageReportData(kind);
  final generatedAt = appSettings.formatDateTimeDisplay(DateTime.now());

  showDialog(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: Colors.grey.shade900,
        insetPadding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: const Color(0xFF1E293B),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${data.title} - Preview',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _triggerSystemPrint(context, data, generatedAt),
                    icon: const Icon(Icons.print, color: Color(0xFF38BDF8), size: 18),
                    label: Text(
                      appSettings.translate('Print'),
                      style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: _buildSharedReportPaper(data, generatedAt),
              ),
            ),
          ],
        ),
      );
    },
  );
}

void showPageDownloadMenu(BuildContext context, Offset offset, ReportKind kind) {
  String lang = appSettings.language;
  String previewText = lang == 'Bangla' ? 'প্রিভিউ ও প্রিন্ট' : (lang == 'Arabic' ? 'معاينة وطباعة' : 'Preview & Print');
  String pdfText = lang == 'Bangla' ? 'পিডিএফ (PDF) ডাউনলোড' : (lang == 'Arabic' ? 'تحميل PDF' : 'Download PDF');
  String excelText = lang == 'Bangla' ? 'এক্সেল (CSV) ডাউনলোড' : (lang == 'Arabic' ? 'تحميل Excel (CSV)' : 'Download Excel (CSV)');

  showMenu(
    context: context,
    position: RelativeRect.fromLTRB(offset.dx, offset.dy + 40, 20, 0),
    items: [
      PopupMenuItem(
        value: 'preview',
        child: Row(
          children: [
            const Icon(Icons.visibility, color: Colors.blue, size: 20),
            const SizedBox(width: 8),
            Text(previewText),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'pdf',
        child: Row(
          children: [
            const Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
            const SizedBox(width: 8),
            Text(pdfText),
          ],
        ),
      ),
      PopupMenuItem(
        value: 'excel',
        child: Row(
          children: [
            const Icon(Icons.table_chart, color: Colors.green, size: 20),
            const SizedBox(width: 8),
            Text(excelText),
          ],
        ),
      ),
    ],
  ).then((value) async {
    if (value == null || !context.mounted) return;
    final data = _buildPageReportData(kind);
    final generatedAt = appSettings.formatDateTimeDisplay(DateTime.now());

    if (value == 'preview') {
      _openPageReportPreview(context, kind);
    } else if (value == 'excel') {
      try {
        final file = await _saveReportFile(
          ext: 'csv',
          content: _buildCsvReportForPage(data),
          prefix: data.filePrefix,
        );
        if (!context.mounted) return;
        _showDownloadPopupWithOpen(context, file, 'Excel (CSV)');
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } else if (value == 'pdf') {
      try {
        final file = await _saveRealPdfReport(data, generatedAt);
        if (!context.mounted) return;
        _showDownloadPopupWithOpen(context, file, 'PDF');
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF export failed: $e')),
        );
      }
    }
  });
}

void showStandardSortMenu(BuildContext context, Offset offset, Function(String) onSelected) {
  showMenu(
    context: context,
    position: RelativeRect.fromLTRB(offset.dx, offset.dy + 40, 20, 0),
    items: const [
      PopupMenuItem(value: 'Date New-Old', child: Text('Sort by Date (Newest to Oldest)')),
      PopupMenuItem(value: 'Date Old-New', child: Text('Sort by Date (Oldest to Newest)')),
      PopupMenuItem(value: 'Name A-Z', child: Text('Sort by Name (A to Z)')),
      PopupMenuItem(value: 'Name Z-A', child: Text('Sort by Name (Z to A)')),
      PopupMenuItem(value: 'Number Large-Small', child: Text('Sort by Number (Large to Small)')),
      PopupMenuItem(value: 'Number Small-Large', child: Text('Sort by Number (Small to Large)')),
    ],
  ).then((value) {
    if (value != null) {
      onSelected(value);
    }
  });
}

void showLocalizedDeleteDialog({
  required BuildContext context,
  required bool isImportant,
  required String itemName,
  required VoidCallback onDeleteConfirmed,
}) {
  String lang = appSettings.language;
  String title1 = lang == 'Bangla' ? 'নিশ্চিতকরণ' : (lang == 'Arabic' ? 'تأكيد' : 'Confirmation');
  String msg1 = lang == 'Bangla'
      ? 'আপনি কি আসলেই "$itemName" ডিলিট করতে চান?'
      : (lang == 'Arabic' ? 'هل أنت متأكد أنك تريد حذف "$itemName"؟' : 'Are you sure you want to delete "$itemName"?');

  String warningMsg = lang == 'Bangla'
      ? 'সতর্কতা: এটি অন্য কোনো রেকর্ডের সাথে জড়িত। ডিলিট করলে ডাটা প্রভাবিত হতে পারে। নিশ্চিত?'
      : (lang == 'Arabic' ? 'تحذير: هذا مرتبط بسجل آخر. هل أنت متأكد؟' : 'Warning: This is linked with other records. Are you sure?');

  String yesText = lang == 'Bangla' ? 'হ্যাঁ' : (lang == 'Arabic' ? 'نعم' : 'Yes');
  String noText = lang == 'Bangla' ? 'না' : (lang == 'Arabic' ? 'لا' : 'No');

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title1),
      content: Text(isImportant ? warningMsg : msg1),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(noText)),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () {
            Navigator.pop(ctx);
            onDeleteConfirmed();
          },
          child: Text(yesText, style: const TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}

Future<void> _pushAutoHideScreen(BuildContext context, Widget screen) async {
  appSettings.resetAllHiddenAmounts();
  await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  appSettings.resetAllHiddenAmounts();
}

// ----------------- Pin Lock Screen -----------------
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final TextEditingController _pinController = TextEditingController();

  void _verifyPin(BuildContext context) {
    if (_pinController.text == appSettings.appPin || appSettings.useNoneLock || !appSettings.usePinLock) {
      appSettings.resetAllHiddenAmounts();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainHomeScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wrong PIN! Please try again.'), backgroundColor: Colors.red),
      );
      _pinController.clear();
      setState(() {});
    }
  }

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: Text(appSettings.translate('Language')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    title: const Text('Arabic (العربية)'),
                    value: 'Arabic',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                        setState(() {});
                      }
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Bangla (বাংলা)'),
                    value: 'Bangla',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                        setState(() {});
                      }
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('English'),
                    value: 'English',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                        setState(() {});
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(appSettings.language == 'Bangla' ? 'বন্ধ করুন' : (appSettings.language == 'Arabic' ? 'إغلاق' : 'Close')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showForgotPinDialog(BuildContext context) {
    final TextEditingController identifierController = TextEditingController();
    final TextEditingController newPinController = TextEditingController();
    final TextEditingController confirmPinController = TextEditingController();
    bool obscureNewPin = true;
    bool obscureConfirmPin = true;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: const Text('Reset PIN'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Enter your registered Email, Birth Date (DD-MM-YYYY), or Mobile Number to verify & set a new PIN.',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: identifierController,
                      decoration: const InputDecoration(labelText: 'Email / Birth Date / Mobile', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPinController,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: obscureNewPin,
                      decoration: InputDecoration(
                        labelText: 'New 4-Digit PIN',
                        border: const OutlineInputBorder(),
                        counterText: '',
                        suffixIcon: IconButton(
                          icon: Icon(obscureNewPin ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setStateDialog(() => obscureNewPin = !obscureNewPin),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPinController,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      obscureText: obscureConfirmPin,
                      decoration: InputDecoration(
                        labelText: 'Re-Type 4-Digit PIN',
                        border: const OutlineInputBorder(),
                        counterText: '',
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirmPin ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setStateDialog(() => obscureConfirmPin = !obscureConfirmPin),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    String input = identifierController.text.trim();
                    bool isValidUser =
                        input == appSettings.profileEmail ||
                        input == appSettings.profileBirthDate ||
                        input == appSettings.profileMobile;

                    if (!isValidUser) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Error: Information does not match!'), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    if (newPinController.text.length != 4 || newPinController.text != confirmPinController.text) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Error: PIN must be 4 digits and match!'), backgroundColor: Colors.red),
                      );
                      return;
                    }

                    appSettings.updatePin(newPinController.text);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN successfully updated')));
                    setState(() {});
                  },
                  child: const Text('Reset'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.account_balance_wallet_rounded, size: 60, color: Color(0xFF10B981)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    appSettings.getAppTitle(),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 24),
                  Text(appSettings.translate('Enter Your PIN'), style: TextStyle(fontSize: 16, color: Colors.grey.shade400)),
                  const SizedBox(height: 24),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (index) {
                          return Container(
                            width: 55,
                            height: 55,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E293B),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF10B981), width: 1.5),
                            ),
                            child: Center(
                              child: Text(
                                _pinController.text.length > index ? '•' : '',
                                style: const TextStyle(color: Colors.white, fontSize: 28),
                              ),
                            ),
                          );
                        }),
                      ),
                      SizedBox(
                        width: 250,
                        height: 60,
                        child: TextField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          style: const TextStyle(color: Colors.transparent),
                          cursorColor: Colors.transparent,
                          decoration: const InputDecoration(counterText: '', border: InputBorder.none),
                          onChanged: (value) {
                            setState(() {});
                            if (value.length == 4) _verifyPin(context);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      ),
                      onPressed: () => _verifyPin(context),
                      child: Text(appSettings.translate('Unlock'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => _showForgotPinDialog(context),
                    child: Text(
                      appSettings.translate('Forgot PIN?'),
                      style: const TextStyle(color: Color(0xFF38BDF8), fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: InkWell(
                      onTap: () => _showLanguageDialog(context),
                      borderRadius: BorderRadius.circular(30),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E293B),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.language, color: Color(0xFF38BDF8), size: 20),
                            const SizedBox(width: 8),
                            Text(
                              appSettings.language == 'Bangla'
                                  ? 'ভাষা পরিবর্তন'
                                  : (appSettings.language == 'Arabic' ? 'تغيير اللغة' : 'Change Language'),
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- Dashboard Analytics Screen -----------------
class DashboardAnalyticsScreen extends StatefulWidget {
  const DashboardAnalyticsScreen({super.key});

  @override
  State<DashboardAnalyticsScreen> createState() => _DashboardAnalyticsScreenState();
}

class _DashboardAnalyticsScreenState extends State<DashboardAnalyticsScreen> {
  static const String screenKey = 'dashboard_screen';

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    double income = appSettings.getTotalIncome();
    double expense = appSettings.getTotalExpense();
    double balance = appSettings.getCurrentBalance();
    double totalGiven = appSettings.getTotalGiven();
    double totalTaken = appSettings.getTotalTaken();

    List<int> years = List.generate(110, (index) => 1990 + index);

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Dashboard Analytics')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              tooltip: 'Hide / Show Amounts',
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(appSettings.translate('This Month')),
                      selected: appSettings.timeFilter == 'This Month',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) {
                        appSettings.setTimeFilter('This Month');
                        appSettings.setMonthYear(DateTime.now().month, DateTime.now().year);
                        setState(() {});
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Months')),
                      selected: appSettings.timeFilter == 'Custom Months',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) {
                        appSettings.setTimeFilter('Custom Months');
                        setState(() {});
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Years')),
                      selected: appSettings.timeFilter == 'Custom Years',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) {
                        appSettings.setTimeFilter('Custom Years');
                        setState(() {});
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Range')),
                      selected: appSettings.timeFilter == 'Custom Range',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) {
                        appSettings.setTimeFilter('Custom Range');
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (appSettings.timeFilter == 'Custom Months')
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: appSettings.selectedMonthIndex,
                        dropdownColor: Theme.of(context).cardColor,
                        decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(appSettings.getLocalizedMonth(i + 1)))),
                        onChanged: (val) {
                          if (val != null) {
                            appSettings.setMonthYear(val, appSettings.selectedYear);
                            setState(() {});
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: appSettings.selectedYear,
                        dropdownColor: Theme.of(context).cardColor,
                        decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            appSettings.setMonthYear(appSettings.selectedMonthIndex, val);
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ],
                ),
              if (appSettings.timeFilter == 'Custom Years')
                DropdownButtonFormField<int>(
                  value: appSettings.selectedYear,
                  dropdownColor: Theme.of(context).cardColor,
                  decoration: InputDecoration(labelText: appSettings.translate('Year'), border: const OutlineInputBorder()),
                  items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      appSettings.setMonthYear(appSettings.selectedMonthIndex, val);
                      setState(() {});
                    }
                  },
                ),
              if (appSettings.timeFilter == 'Custom Range')
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: appSettings.customStartDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                            locale: const Locale('en', 'US'),
                          );
                          if (picked != null) {
                            appSettings.setCustomDateRange(picked, appSettings.customEndDate ?? picked);
                            setState(() {});
                          }
                        },
                        child: AbsorbPointer(
                          child: TextField(
                            controller: TextEditingController(
                              text: appSettings.customStartDate != null
                                  ? appSettings.localizeNumber(appSettings.customStartDate.toString().substring(0, 10))
                                  : appSettings.translate('Start Date'),
                            ),
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: appSettings.translate('Start Date'),
                              suffixIcon: const Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: appSettings.customEndDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                            locale: const Locale('en', 'US'),
                          );
                          if (picked != null) {
                            appSettings.setCustomDateRange(appSettings.customStartDate ?? picked, picked);
                            setState(() {});
                          }
                        },
                        child: AbsorbPointer(
                          child: TextField(
                            controller: TextEditingController(
                              text: appSettings.customEndDate != null
                                  ? appSettings.localizeNumber(appSettings.customEndDate.toString().substring(0, 10))
                                  : appSettings.translate('End Date'),
                            ),
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: appSettings.translate('End Date'),
                              suffixIcon: const Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              Text(appSettings.translate('Financial Overview Summary'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Current Balance'), style: const TextStyle(color: Colors.grey)),
                        Text(
                          appSettings.formatAmount(balance, screenKey, suffix: ' $curr'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: balance >= 0 ? const Color(0xFF10B981) : Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Total Income'), style: const TextStyle(color: Colors.grey)),
                        Text(
                          appSettings.formatAmount(income, screenKey, suffix: ' $curr'),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Total Expense'), style: const TextStyle(color: Colors.grey)),
                        Text(
                          appSettings.formatAmount(expense, screenKey, suffix: ' $curr'),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(appSettings.translate('Loan & Debt Overview'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Total Loan Given'), style: const TextStyle(color: Colors.grey)),
                        Text(
                          appSettings.formatAmount(totalGiven, screenKey, suffix: ' $curr'),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(appSettings.translate('Total Loan Taken'), style: const TextStyle(color: Colors.grey)),
                        Text(
                          appSettings.formatAmount(totalTaken, screenKey, suffix: ' $curr'),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------- Calculators Hub Screen -----------------
class CalculatorsHubScreen extends StatefulWidget {
  const CalculatorsHubScreen({super.key});

  @override
  State<CalculatorsHubScreen> createState() => _CalculatorsHubScreenState();
}

class _CalculatorsHubScreenState extends State<CalculatorsHubScreen> {
  int selectedCalcIndex = 0;

  String calcDisplay = '0';

  double loanAmount = 100000;
  double interestRate = 10.0;
  int tenureMonths = 12;

  double monthlySip = 5000;
  double sipReturnRate = 12.0;
  int sipYears = 5;

  String _evaluateSimpleExpression(String expr) {
    try {
      String clean = expr.replaceAll(' ', '');
      if (clean.isEmpty) return '0';
      if (!RegExp(r'^[0-9+\-*/().]+$').hasMatch(clean)) return 'Error';

      while (clean.contains('(')) {
        final closeIdx = clean.indexOf(')');
        if (closeIdx == -1) return 'Error';
        final openIdx = clean.substring(0, closeIdx).lastIndexOf('(');
        if (openIdx == -1) return 'Error';
        final inner = clean.substring(openIdx + 1, closeIdx);
        final innerVal = _evaluateFlatExpression(inner);
        if (innerVal == null || innerVal.isNaN || innerVal.isInfinite) return 'Error';
        clean = clean.replaceRange(openIdx, closeIdx + 1, _formatNum(innerVal));
      }

      final result = _evaluateFlatExpression(clean);
      if (result == null || result.isNaN || result.isInfinite) return 'Error';
      return _formatNum(result);
    } catch (_) {
      return 'Error';
    }
  }

  double? _evaluateFlatExpression(String expr) {
    final tokenReg = RegExp(r'(\d+\.?\d*|[+\-*/])');
    final matches = tokenReg.allMatches(expr).map((m) => m.group(0)!).toList();
    if (matches.isEmpty) return null;

    final List<String> tokens = [];
    for (int i = 0; i < matches.length; i++) {
      final t = matches[i];
      if ((t == '-' || t == '+') && (i == 0 || ['+', '-', '*', '/'].contains(matches[i - 1]))) {
        if (i + 1 < matches.length && double.tryParse(matches[i + 1]) != null) {
          tokens.add('$t${matches[i + 1]}');
          i++;
          continue;
        }
      }
      tokens.add(t);
    }

    final List<String> mdTokens = [];
    int i = 0;
    while (i < tokens.length) {
      final t = tokens[i];
      if ((t == '*' || t == '/') && mdTokens.isNotEmpty && i + 1 < tokens.length) {
        final left = double.tryParse(mdTokens.removeLast());
        final right = double.tryParse(tokens[i + 1]);
        if (left == null || right == null) return null;
        if (t == '/' && right == 0) return null;
        final res = t == '*' ? left * right : left / right;
        mdTokens.add(res.toString());
        i += 2;
      } else {
        mdTokens.add(t);
        i++;
      }
    }

    double? total = double.tryParse(mdTokens[0]);
    if (total == null) return null;
    int j = 1;
    while (j + 1 < mdTokens.length) {
      final op = mdTokens[j];
      final val = double.tryParse(mdTokens[j + 1]);
      if (val == null) return null;
      if (op == '+') {
        total = total! + val;
      } else if (op == '-') {
        total = total! - val;
      } else {
        return null;
      }
      j += 2;
    }
    return total;
  }

  String _formatNum(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(appSettings.translate('Calculators'))),
        body: Column(
          children: [
            Container(
              color: Theme.of(context).cardColor,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  TextButton(
                    onPressed: () => setState(() => selectedCalcIndex = 0),
                    child: Text(
                      'General',
                      style: TextStyle(color: selectedCalcIndex == 0 ? const Color(0xFF10B981) : Colors.grey),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => selectedCalcIndex = 1),
                    child: Text(
                      'Loan / EMI',
                      style: TextStyle(color: selectedCalcIndex == 1 ? const Color(0xFF10B981) : Colors.grey),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => selectedCalcIndex = 2),
                    child: Text(
                      'SIP / Interest',
                      style: TextStyle(color: selectedCalcIndex == 2 ? const Color(0xFF10B981) : Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: selectedCalcIndex == 0
                  ? _buildGeneralCalculator()
                  : (selectedCalcIndex == 1 ? _buildLoanCalculator() : _buildSipCalculator()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralCalculator() {
    return Column(
      children: [
        Expanded(
          child: Container(
            alignment: Alignment.bottomRight,
            padding: const EdgeInsets.all(24),
            child: Text(
              appSettings.localizeNumber(calcDisplay),
              style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          color: Theme.of(context).cardColor,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _calcBtn('C', Colors.red),
                  _calcBtn('(', Colors.grey),
                  _calcBtn(')', Colors.grey),
                  _calcBtn('/', Colors.orange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _calcBtn('7', Colors.blueGrey),
                  _calcBtn('8', Colors.blueGrey),
                  _calcBtn('9', Colors.blueGrey),
                  _calcBtn('*', Colors.orange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _calcBtn('4', Colors.blueGrey),
                  _calcBtn('5', Colors.blueGrey),
                  _calcBtn('6', Colors.blueGrey),
                  _calcBtn('-', Colors.orange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _calcBtn('1', Colors.blueGrey),
                  _calcBtn('2', Colors.blueGrey),
                  _calcBtn('3', Colors.blueGrey),
                  _calcBtn('+', Colors.orange),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _calcBtn('0', Colors.blueGrey),
                  _calcBtn('.', Colors.blueGrey),
                  _calcBtn('⌫', Colors.amber.shade800),
                  _calcBtn('=', const Color(0xFF10B981)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _calcBtn(String val, Color color) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color, minimumSize: const Size(70, 50)),
      onPressed: () {
        setState(() {
          if (val == 'C') {
            calcDisplay = '0';
          } else if (val == '⌫') {
            if (calcDisplay.length <= 1 || calcDisplay == 'Error') {
              calcDisplay = '0';
            } else {
              calcDisplay = calcDisplay.substring(0, calcDisplay.length - 1);
            }
          } else if (val == '=') {
            calcDisplay = _evaluateSimpleExpression(calcDisplay);
          } else if (calcDisplay == '0' || calcDisplay == 'Error') {
            calcDisplay = val;
          } else {
            calcDisplay += val;
          }
        });
      },
      child: Text(appSettings.localizeNumber(val), style: const TextStyle(fontSize: 20, color: Colors.white)),
    );
  }

  Widget _buildLoanCalculator() {
    final double monthlyRate = (interestRate / 12) / 100;
    double emi = 0;
    if (tenureMonths > 0) {
      if (monthlyRate == 0) {
        emi = loanAmount / tenureMonths;
      } else {
        final factor = pow(1 + monthlyRate, tenureMonths).toDouble();
        emi = (loanAmount * monthlyRate * factor) / (factor - 1);
      }
    }
    final double totalPayable = emi * tenureMonths;
    final double totalInterest = (totalPayable - loanAmount).clamp(0, double.infinity);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [
          const Text('Loan Amount & EMI Estimator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Principal: ${appSettings.localizeNumber(loanAmount.round())} ${appSettings.currency}'),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle, color: Colors.red),
                    onPressed: () => setState(() => loanAmount = (loanAmount - 5000).clamp(1000, 10000000)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.green),
                    onPressed: () => setState(() => loanAmount = (loanAmount + 5000).clamp(1000, 10000000)),
                  ),
                ],
              ),
            ],
          ),
          Slider(
            value: loanAmount,
            min: 1000,
            max: 1000000,
            divisions: 100,
            activeColor: const Color(0xFF10B981),
            onChanged: (v) => setState(() => loanAmount = v),
          ),
          const SizedBox(height: 8),
          Text('Interest Rate: ${appSettings.localizeNumber(interestRate.toStringAsFixed(1))}%'),
          Slider(
            value: interestRate,
            min: 1,
            max: 30,
            divisions: 58,
            activeColor: const Color(0xFF38BDF8),
            onChanged: (v) => setState(() => interestRate = v),
          ),
          const SizedBox(height: 8),
          Text('Tenure: ${appSettings.localizeNumber(tenureMonths)} Months'),
          Slider(
            value: tenureMonths.toDouble(),
            min: 3,
            max: 120,
            divisions: 117,
            activeColor: Colors.amber,
            onChanged: (v) => setState(() => tenureMonths = v.round()),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Monthly EMI', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '${appSettings.localizeNumber(emi.toStringAsFixed(2))} ${appSettings.currency}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Interest'),
                      Text('${appSettings.localizeNumber(totalInterest.toStringAsFixed(2))} ${appSettings.currency}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Payable'),
                      Text(
                        '${appSettings.localizeNumber(totalPayable.toStringAsFixed(2))} ${appSettings.currency}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSipCalculator() {
    final int months = sipYears * 12;
    final double monthlyRate = (sipReturnRate / 12) / 100;
    double futureValue = 0;
    if (monthlyRate == 0) {
      futureValue = monthlySip * months;
    } else {
      futureValue = monthlySip * ((pow(1 + monthlyRate, months) - 1) / monthlyRate) * (1 + monthlyRate);
    }
    final double investedAmount = monthlySip * months;
    final double estReturn = (futureValue - investedAmount).clamp(0, double.infinity);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(
        children: [
          const Text('SIP & Long-term Growth Estimator', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          Text('Monthly Investment: ${appSettings.localizeNumber(monthlySip.round())} ${appSettings.currency}'),
          Slider(
            value: monthlySip,
            min: 500,
            max: 200000,
            divisions: 199,
            activeColor: const Color(0xFF10B981),
            onChanged: (v) => setState(() => monthlySip = v),
          ),
          Text('Expected Annual Return: ${appSettings.localizeNumber(sipReturnRate.toStringAsFixed(1))}%'),
          Slider(
            value: sipReturnRate,
            min: 1,
            max: 30,
            divisions: 58,
            activeColor: const Color(0xFF38BDF8),
            onChanged: (v) => setState(() => sipReturnRate = v),
          ),
          Text('Time Period: ${appSettings.localizeNumber(sipYears)} Years'),
          Slider(
            value: sipYears.toDouble(),
            min: 1,
            max: 30,
            divisions: 29,
            activeColor: Colors.amber,
            onChanged: (v) => setState(() => sipYears = v.round()),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Invested Amount'),
                      Text('${appSettings.localizeNumber(investedAmount.toStringAsFixed(2))} ${appSettings.currency}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Est. Returns'),
                      Text(
                        '${appSettings.localizeNumber(estReturn.toStringAsFixed(2))} ${appSettings.currency}',
                        style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Value', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        '${appSettings.localizeNumber(futureValue.toStringAsFixed(2))} ${appSettings.currency}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------- App Drawer Widget -----------------
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _showThemeDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: Text(appSettings.translate('Theme')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<ThemeMode>(
                    title: const Text('Dark'),
                    value: ThemeMode.dark,
                    groupValue: appSettings.themeMode,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setTheme(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    title: const Text('Light'),
                    value: ThemeMode.light,
                    groupValue: appSettings.themeMode,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setTheme(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                  RadioListTile<ThemeMode>(
                    title: const Text('System Default'),
                    value: ThemeMode.system,
                    groupValue: appSettings.themeMode,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setTheme(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
              ],
            );
          },
        );
      },
    );
  }

  void _showLanguageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateDialog) {
            return AlertDialog(
              title: Text(appSettings.translate('Language')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    title: const Text('Arabic (العربية)'),
                    value: 'Arabic',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('Bangla (বাংলা)'),
                    value: 'Bangla',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                  RadioListTile<String>(
                    title: const Text('English'),
                    value: 'English',
                    groupValue: appSettings.language,
                    activeColor: const Color(0xFF10B981),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setLanguage(val);
                        setStateDialog(() {});
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF10B981)),
              accountName: Text(appSettings.profileName, style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text(appSettings.profileEmail),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                backgroundImage: appSettings.profileImagePath.isNotEmpty ? FileImage(File(appSettings.profileImagePath)) : null,
                child: appSettings.profileImagePath.isEmpty
                    ? const Icon(Icons.person, size: 40, color: Color(0xFF10B981))
                    : null,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: Text(appSettings.translate('Dashboard Analytics')),
              onTap: () {
                Navigator.pop(context);
                _pushAutoHideScreen(context, const DashboardAnalyticsScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.track_changes),
              title: Text(appSettings.translate('Goals')),
              onTap: () {
                Navigator.pop(context);
                _pushAutoHideScreen(context, const SavingsScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.calculate),
              title: Text(appSettings.translate('Calculators')),
              onTap: () {
                Navigator.pop(context);
                _pushAutoHideScreen(context, const CalculatorsHubScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: Text(appSettings.translate('Categories')),
              onTap: () {
                Navigator.pop(context);
                _pushAutoHideScreen(context, const CategoriesScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance),
              title: Text(appSettings.translate('Accounts')),
              onTap: () {
                Navigator.pop(context);
                _pushAutoHideScreen(context, const AccountsScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.palette),
              title: Text(appSettings.translate('Theme')),
              onTap: () {
                Navigator.pop(context);
                _showThemeDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(appSettings.translate('Language')),
              onTap: () {
                Navigator.pop(context);
                _showLanguageDialog(context);
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.info),
              title: Text(appSettings.translate('About App')),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(appSettings.translate('About App')),
                    content: const Text('Account Book v1.0.0\nDeveloped for daily financial ledger & transaction management.'),
                    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------- Quick Access Interactive Screens -----------------

// 1. Accounts Screen
class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});
  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  static const String screenKey = 'accounts_screen';

  void _showAddEditDialog({int? index, AccountModel? account}) {
    final nameC = TextEditingController(text: account?.name ?? '');
    final typeC = TextEditingController(text: account?.type ?? 'Bank');
    final detC = TextEditingController(text: account?.details ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appSettings.translate(index == null ? 'Add Account' : 'Edit Account')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameC, decoration: InputDecoration(labelText: appSettings.translate('Account Name'), border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: typeC, decoration: InputDecoration(labelText: appSettings.translate('Type'), border: const OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: detC, decoration: InputDecoration(labelText: appSettings.translate('Details / Account Number'), border: const OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
          ElevatedButton(
            onPressed: () {
              if (nameC.text.isNotEmpty) {
                if (index == null) {
                  appSettings.addAccount(nameC.text, typeC.text, detC.text);
                } else {
                  appSettings.updateAccount(index, nameC.text, typeC.text, detC.text);
                }
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            child: Text(appSettings.translate('Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Accounts')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.accounts,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortAccounts(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView.builder(
            itemCount: appSettings.accounts.length,
            itemBuilder: (context, index) {
              final acc = appSettings.accounts[index];
              double accBal = appSettings.getAccountBalance(acc.name);

              return Card(
                color: Theme.of(context).cardColor,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () {
                    appSettings.setDefaultAccount(index);
                    setState(() {});
                  },
                  leading: CircleAvatar(
                    backgroundColor: acc.isDefault ? const Color(0xFF10B981).withOpacity(0.2) : Colors.grey.withOpacity(0.1),
                    child: Icon(
                      acc.isDefault ? Icons.check : Icons.account_balance_wallet,
                      color: acc.isDefault ? const Color(0xFF10B981) : Colors.grey,
                    ),
                  ),
                  title: Text(appSettings.translate(acc.name), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(appSettings.translate(acc.type)),
                      const SizedBox(height: 2),
                      Text(appSettings.localizeNumber(acc.details), style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(
                        appSettings.formatAmount(accBal, screenKey, prefix: '${appSettings.translate('Current Balance')}: ', suffix: ' $curr'),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                      ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                        onPressed: () => _showAddEditDialog(index: index, account: acc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                        onPressed: () {
                          if (appSettings.accounts.length <= 1) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Cannot delete the last remaining account!')),
                            );
                            return;
                          }
                          showLocalizedDeleteDialog(
                            context: context,
                            isImportant: true,
                            itemName: acc.name,
                            onDeleteConfirmed: () {
                              appSettings.removeAccount(index);
                              setState(() {});
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddEditDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 2. Budget Screen
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  static const String screenKey = 'budget_screen';

  void _showAddEditBudgetDialog({int? index, BudgetModel? budget}) {
    String selectedCategory = budget?.category ?? appSettings.categories[0];
    final amountC = TextEditingController(text: budget != null ? budget.amount.toString() : '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateSheet) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(index == null ? 'Add New Budget' : 'Edit Budget', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: appSettings.categories.contains(selectedCategory) ? selectedCategory : appSettings.categories[0],
                dropdownColor: Theme.of(context).cardColor,
                decoration: const InputDecoration(labelText: 'Select Category', border: OutlineInputBorder()),
                items: appSettings.categories.map((c) => DropdownMenuItem(value: c, child: Text(appSettings.translate(c)))).toList(),
                onChanged: (val) {
                  if (val != null) setStateSheet(() => selectedCategory = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (amountC.text.isNotEmpty) {
                      double amt = double.tryParse(amountC.text) ?? 0.0;
                      if (index == null) {
                        appSettings.addBudget(selectedCategory, amt);
                      } else {
                        appSettings.updateBudget(index, selectedCategory, amt);
                      }
                      Navigator.pop(ctx);
                      setState(() {});
                    }
                  },
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Budget')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.budget,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortBudgets(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: appSettings.budgets.isEmpty
              ? const Center(child: Text('No budget found', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: appSettings.budgets.length,
                  itemBuilder: (context, index) {
                    final b = appSettings.budgets[index];

                    return Card(
                      color: Theme.of(context).cardColor,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.track_changes, color: Color(0xFF10B981)),
                        title: Text(appSettings.translate(b.category)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(b.amount, screenKey, prefix: '$curr '),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                              onPressed: () => _showAddEditBudgetDialog(index: index, budget: b),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                              onPressed: () {
                                showLocalizedDeleteDialog(
                                  context: context,
                                  isImportant: false,
                                  itemName: b.category,
                                  onDeleteConfirmed: () {
                                    appSettings.removeBudget(index);
                                    setState(() {});
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddEditBudgetDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 3. Categories Screen
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  void _showAddCategoryDialog({int? index, String? category}) {
    final catController = TextEditingController(text: category ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Add Category' : 'Edit Category'),
        content: TextField(controller: catController, decoration: const InputDecoration(labelText: 'Category Name', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (catController.text.isNotEmpty) {
                if (index == null) {
                  appSettings.addCategory(catController.text);
                } else {
                  appSettings.updateCategory(index, catController.text);
                }
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Categories')),
          actions: [
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.categories,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortCategories(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView.builder(
            itemCount: appSettings.categories.length,
            itemBuilder: (context, index) {
              final cat = appSettings.categories[index];
              return Card(
                color: Theme.of(context).cardColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.category, color: Color(0xFF10B981)),
                  title: Text(appSettings.translate(cat)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                        onPressed: () => _showAddCategoryDialog(index: index, category: cat),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                        onPressed: () {
                          if (appSettings.categories.length > 1) {
                            showLocalizedDeleteDialog(
                              context: context,
                              isImportant: true,
                              itemName: cat,
                              onDeleteConfirmed: () {
                                appSettings.removeCategory(index);
                                setState(() {});
                              },
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cannot delete all categories!')));
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddCategoryDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 4. Fund Shopping Screen
class FundShoppingScreen extends StatefulWidget {
  const FundShoppingScreen({super.key});
  @override
  State<FundShoppingScreen> createState() => _FundShoppingScreenState();
}

class _FundShoppingScreenState extends State<FundShoppingScreen> {
  static const String screenKey = 'shopping_screen';

  void _showAddShoppingDialog({int? index, ShoppingItem? item}) {
    final itemController = TextEditingController(text: item?.name ?? '');
    final amountController = TextEditingController(text: item != null ? item.amount.toString() : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Add Shopping Item' : 'Edit Shopping Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: itemController, decoration: const InputDecoration(labelText: 'Item Name', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Estimated Amount', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (itemController.text.isNotEmpty) {
                double amt = double.tryParse(amountController.text) ?? 0.0;
                if (index == null) {
                  appSettings.addShoppingItem(itemController.text, amt);
                } else {
                  appSettings.updateShoppingItem(index, itemController.text, amt);
                }
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Shopping')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.shopping,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortShopping(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: appSettings.shoppingList.isEmpty
              ? const Center(child: Text('Your shopping list is empty', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: appSettings.shoppingList.length,
                  itemBuilder: (context, index) {
                    final item = appSettings.shoppingList[index];

                    return Card(
                      color: Theme.of(context).cardColor,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Checkbox(
                          value: item.isChecked,
                          activeColor: const Color(0xFF10B981),
                          onChanged: (val) {
                            appSettings.toggleShoppingCheck(index);
                            setState(() {});
                          },
                        ),
                        title: Text(
                          appSettings.translate(item.name),
                          style: TextStyle(decoration: item.isChecked ? TextDecoration.lineThrough : null),
                        ),
                        subtitle: Text(appSettings.formatAmount(item.amount, screenKey, prefix: '$curr ')),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                              onPressed: () => _showAddShoppingDialog(index: index, item: item),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                              onPressed: () {
                                showLocalizedDeleteDialog(
                                  context: context,
                                  isImportant: false,
                                  itemName: item.name,
                                  onDeleteConfirmed: () {
                                    appSettings.removeShoppingItem(index);
                                    setState(() {});
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddShoppingDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 5. Reminders Screen
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});
  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  static const String screenKey = 'reminders_screen';

  void _showAddReminderDialog({int? index, ReminderModel? reminder}) {
    final titleC = TextEditingController(text: reminder?.title ?? '');
    final amountC = TextEditingController(text: reminder != null ? reminder.amount.toString() : '');
    String selectedDay = reminder?.dueDate ?? '1';
    List<String> daysList = List.generate(31, (i) => (i + 1).toString());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(index == null ? 'Add Bill Reminder' : 'Edit Bill Reminder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleC, decoration: const InputDecoration(labelText: 'Bill Title', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(
                controller: amountC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: daysList.contains(selectedDay) ? selectedDay : '1',
                dropdownColor: Theme.of(context).cardColor,
                decoration: const InputDecoration(labelText: 'Due Date (Day of Month)', border: OutlineInputBorder()),
                items: daysList.map((d) => DropdownMenuItem(value: d, child: Text('Day $d'))).toList(),
                onChanged: (val) {
                  if (val != null) setStateDialog(() => selectedDay = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (titleC.text.isNotEmpty && amountC.text.isNotEmpty) {
                  double amt = double.tryParse(amountC.text) ?? 0.0;
                  if (index == null) {
                    appSettings.addReminder(titleC.text, amt, selectedDay);
                  } else {
                    appSettings.updateReminder(index, titleC.text, amt, selectedDay);
                  }
                  Navigator.pop(ctx);
                  setState(() {});
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Reminder')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.reminders,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortReminders(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: appSettings.reminders.isEmpty
              ? const Center(child: Text('No reminders found', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: appSettings.reminders.length,
                  itemBuilder: (context, index) {
                    final rem = appSettings.reminders[index];

                    return Card(
                      color: Theme.of(context).cardColor,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.notifications_active, color: Color(0xFF10B981)),
                        title: Text(appSettings.translate(rem.title)),
                        subtitle: Text('Due Day: ${appSettings.localizeNumber(rem.dueDate)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(rem.amount, screenKey, prefix: '$curr '),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                              onPressed: () => _showAddReminderDialog(index: index, reminder: rem),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                              onPressed: () {
                                showLocalizedDeleteDialog(
                                  context: context,
                                  isImportant: false,
                                  itemName: rem.title,
                                  onDeleteConfirmed: () {
                                    appSettings.removeReminder(index);
                                    setState(() {});
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddReminderDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 6. Repeated Transactions Screen
class RepeatedTransactionsScreen extends StatefulWidget {
  const RepeatedTransactionsScreen({super.key});
  @override
  State<RepeatedTransactionsScreen> createState() => _RepeatedTransactionsScreenState();
}

class _RepeatedTransactionsScreenState extends State<RepeatedTransactionsScreen> {
  static const String screenKey = 'repeated_screen';

  void _showAddRepeatedDialog({int? index, RepeatedTransactionModel? repeated}) {
    final titleC = TextEditingController(text: repeated?.title ?? '');
    final amountC = TextEditingController(text: repeated != null ? repeated.amount.toString() : '');
    String selectedDay = repeated?.frequency ?? '1';
    List<String> daysList = List.generate(31, (i) => (i + 1).toString());

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(index == null ? 'Add Repeated Transaction' : 'Edit Repeated Transaction'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleC, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(
                controller: amountC,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: daysList.contains(selectedDay) ? selectedDay : '1',
                dropdownColor: Theme.of(context).cardColor,
                decoration: const InputDecoration(labelText: 'Frequency (Day of Month)', border: OutlineInputBorder()),
                items: daysList.map((d) => DropdownMenuItem(value: d, child: Text('Day $d of every month'))).toList(),
                onChanged: (val) {
                  if (val != null) setStateDialog(() => selectedDay = val);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (titleC.text.isNotEmpty && amountC.text.isNotEmpty) {
                  double amt = double.tryParse(amountC.text) ?? 0.0;
                  if (index == null) {
                    appSettings.addRepeatedTransaction(titleC.text, amt, selectedDay);
                  } else {
                    appSettings.updateRepeatedTransaction(index, titleC.text, amt, selectedDay);
                  }
                  Navigator.pop(ctx);
                  setState(() {});
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Repeat')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.repeated,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortRepeated(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: appSettings.repeatedTransactions.isEmpty
              ? const Center(child: Text('No repeated transactions found', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  itemCount: appSettings.repeatedTransactions.length,
                  itemBuilder: (context, index) {
                    final rep = appSettings.repeatedTransactions[index];

                    return Card(
                      color: Theme.of(context).cardColor,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.repeat, color: Color(0xFF10B981)),
                        title: Text(appSettings.translate(rep.title)),
                        subtitle: Text('Day ${appSettings.localizeNumber(rep.frequency)} of every month'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              appSettings.formatAmount(rep.amount, screenKey, prefix: '$curr '),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                              onPressed: () => _showAddRepeatedDialog(index: index, repeated: rep),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                              onPressed: () {
                                showLocalizedDeleteDialog(
                                  context: context,
                                  isImportant: false,
                                  itemName: rep.title,
                                  onDeleteConfirmed: () {
                                    appSettings.removeRepeatedTransaction(index);
                                    setState(() {});
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddRepeatedDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// 7. Savings Screen
class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});
  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  static const String screenKey = 'savings_screen';

  void _showAddSavingsDialog({int? index, SavingsModel? savings}) {
    final titleC = TextEditingController(text: savings?.title ?? '');
    final targetC = TextEditingController(text: savings != null ? savings.targetAmount.toString() : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Add Savings Goal' : 'Edit Savings Goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleC, decoration: const InputDecoration(labelText: 'Savings Title', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
              controller: targetC,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Target Amount', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (titleC.text.isNotEmpty && targetC.text.isNotEmpty) {
                double target = double.tryParse(targetC.text) ?? 0.0;
                if (index == null) {
                  appSettings.addSavings(titleC.text, target);
                } else {
                  appSettings.updateSavings(index, titleC.text, target);
                }
                Navigator.pop(ctx);
                setState(() {});
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Savings')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                onPressed: () => showPageDownloadMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  ReportKind.savings,
                ),
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                onPressed: () => showStandardSortMenu(
                  context,
                  (ctx.findRenderObject() as RenderBox).localToGlobal(Offset.zero),
                  (val) {
                    appSettings.sortSavings(val);
                    setState(() {});
                  },
                ),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView.builder(
            itemCount: appSettings.savingsList.length,
            itemBuilder: (context, index) {
              final sav = appSettings.savingsList[index];

              return Card(
                color: Theme.of(context).cardColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.savings, color: Color(0xFF10B981)),
                  title: Text(appSettings.translate(sav.title), style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(appSettings.formatAmount(sav.currentAmount, screenKey, prefix: 'Saved: ', suffix: ' $curr')),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        appSettings.formatAmount(sav.targetAmount, screenKey, prefix: 'Target: ', suffix: ' $curr'),
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                        onPressed: () => _showAddSavingsDialog(index: index, savings: sav),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                        onPressed: () {
                          showLocalizedDeleteDialog(
                            context: context,
                            isImportant: false,
                            itemName: sav.title,
                            onDeleteConfirmed: () {
                              appSettings.removeSavings(index);
                              setState(() {});
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddSavingsDialog(),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// ----------------- Home Screen Content -----------------
class HomeScreenContent extends StatefulWidget {
  const HomeScreenContent({super.key});

  @override
  State<HomeScreenContent> createState() => _HomeScreenContentState();
}

class _HomeScreenContentState extends State<HomeScreenContent> {
  static const String screenKey = 'home_screen';

  Widget _buildQuickAccessIcon(BuildContext context, IconData icon, String label, Widget targetScreen) {
    return InkWell(
      onTap: () => _pushAutoHideScreen(context, targetScreen),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: const Color(0xFF10B981), size: 22),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    List<int> years = List.generate(110, (index) => 1990 + index);

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(appSettings.getAppTitle(), style: const TextStyle(fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
                tooltip: 'Hide / Show Amounts',
                onPressed: () => appSettings.toggleScreenHide(screenKey),
              ),
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Notifications',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No new notifications')),
                  );
                },
              ),
            ],
          ),
          drawer: const AppDrawer(),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appSettings.translate('Current Balance'), style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 8),
                      Text(
                        appSettings.formatAmount(appSettings.getCurrentBalance(), screenKey, suffix: ' $curr'),
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(appSettings.translate('This Month')),
                        selected: appSettings.timeFilter == 'This Month',
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (val) {
                          appSettings.setTimeFilter('This Month');
                          appSettings.setMonthYear(DateTime.now().month, DateTime.now().year);
                          setState(() {});
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(appSettings.translate('Custom Months')),
                        selected: appSettings.timeFilter == 'Custom Months',
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (val) {
                          appSettings.setTimeFilter('Custom Months');
                          setState(() {});
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(appSettings.translate('Custom Years')),
                        selected: appSettings.timeFilter == 'Custom Years',
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (val) {
                          appSettings.setTimeFilter('Custom Years');
                          setState(() {});
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(appSettings.translate('Custom Range')),
                        selected: appSettings.timeFilter == 'Custom Range',
                        selectedColor: const Color(0xFF10B981),
                        onSelected: (val) {
                          appSettings.setTimeFilter('Custom Range');
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (appSettings.timeFilter == 'Custom Months')
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: appSettings.selectedMonthIndex,
                          dropdownColor: Theme.of(context).cardColor,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(appSettings.getLocalizedMonth(i + 1)))),
                          onChanged: (val) {
                            if (val != null) {
                              appSettings.setMonthYear(val, appSettings.selectedYear);
                              setState(() {});
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: appSettings.selectedYear,
                          dropdownColor: Theme.of(context).cardColor,
                          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                          items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              appSettings.setMonthYear(appSettings.selectedMonthIndex, val);
                              setState(() {});
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                if (appSettings.timeFilter == 'Custom Years')
                  DropdownButtonFormField<int>(
                    value: appSettings.selectedYear,
                    dropdownColor: Theme.of(context).cardColor,
                    decoration: InputDecoration(labelText: appSettings.translate('Year'), border: const OutlineInputBorder()),
                    items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        appSettings.setMonthYear(appSettings.selectedMonthIndex, val);
                        setState(() {});
                      }
                    },
                  ),
                if (appSettings.timeFilter == 'Custom Range')
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: appSettings.customStartDate ?? DateTime.now(),
                              firstDate: DateTime(1990),
                              lastDate: DateTime(2100),
                              locale: const Locale('en', 'US'),
                            );
                            if (picked != null) {
                              appSettings.setCustomDateRange(picked, appSettings.customEndDate ?? picked);
                              setState(() {});
                            }
                          },
                          child: AbsorbPointer(
                            child: TextField(
                              controller: TextEditingController(
                                text: appSettings.customStartDate != null
                                    ? appSettings.localizeNumber(appSettings.customStartDate.toString().substring(0, 10))
                                    : appSettings.translate('Start Date'),
                              ),
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                labelText: appSettings.translate('Start Date'),
                                suffixIcon: const Icon(Icons.calendar_today, size: 18),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: appSettings.customEndDate ?? DateTime.now(),
                              firstDate: DateTime(1990),
                              lastDate: DateTime(2100),
                              locale: const Locale('en', 'US'),
                            );
                            if (picked != null) {
                              appSettings.setCustomDateRange(appSettings.customStartDate ?? picked, picked);
                              setState(() {});
                            }
                          },
                          child: AbsorbPointer(
                            child: TextField(
                              controller: TextEditingController(
                                text: appSettings.customEndDate != null
                                    ? appSettings.localizeNumber(appSettings.customEndDate.toString().substring(0, 10))
                                    : appSettings.translate('End Date'),
                              ),
                              decoration: InputDecoration(
                                border: const OutlineInputBorder(),
                                labelText: appSettings.translate('End Date'),
                                suffixIcon: const Icon(Icons.calendar_today, size: 18),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(appSettings.translate('Income'), style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(
                              appSettings.formatAmount(appSettings.getTotalIncome(), screenKey, suffix: ' $curr'),
                              style: const TextStyle(color: Colors.green, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(appSettings.translate('Expense'), style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(
                              appSettings.formatAmount(appSettings.getTotalExpense(), screenKey, suffix: ' $curr'),
                              style: const TextStyle(color: Colors.redAccent, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(appSettings.translate('Quick Access'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildQuickAccessIcon(context, Icons.account_balance_wallet, appSettings.translate('Account'), const AccountsScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.track_changes, appSettings.translate('Budget'), const BudgetScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.category, appSettings.translate('Categories'), const CategoriesScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.notifications_active, appSettings.translate('Reminder'), const RemindersScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.repeat, appSettings.translate('Repeat'), const RepeatedTransactionsScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.savings, appSettings.translate('Savings'), const SavingsScreen()),
                      const SizedBox(width: 12),
                      _buildQuickAccessIcon(context, Icons.shopping_cart, appSettings.translate('Shopping'), const FundShoppingScreen()),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(appSettings.translate('Recent Transactions'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                appSettings.transactions.isEmpty
                    ? const Padding(padding: EdgeInsets.all(20.0), child: Center(child: Text('No transactions found')))
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: appSettings.transactions.length > 4 ? 4 : appSettings.transactions.length,
                        itemBuilder: (context, index) {
                          final txn = appSettings.transactions[index];
                          bool isIncome = txn.type == 'Income';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(10)),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isIncome ? Colors.green : Colors.red).withOpacity(0.2),
                                child: Icon(isIncome ? Icons.add : Icons.remove, color: isIncome ? Colors.green : Colors.red),
                              ),
                              title: Text('${appSettings.translate(txn.category)} (${appSettings.translate(txn.account)})'),
                              subtitle: Text('${appSettings.translate(txn.description)}\n${appSettings.formatDateTimeDisplay(txn.date)}'),
                              isThreeLine: true,
                              trailing: Text(
                                appSettings.formatAmount(txn.amount, screenKey, prefix: '${isIncome ? '+' : '-'} $curr '),
                                style: TextStyle(color: isIncome ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ----------------- Loan & Debt Screen -----------------
class LoanDebtScreen extends StatefulWidget {
  const LoanDebtScreen({super.key});

  @override
  State<LoanDebtScreen> createState() => _LoanDebtScreenState();
}

class _LoanDebtScreenState extends State<LoanDebtScreen> {
  static const String screenKey = 'loan_screen';
  String selectedFilter = 'All';

  void _showAddEditLoanDialog(BuildContext context, {LoanItem? loan}) {
    String loanType = loan?.type ?? 'Given';
    String selectedAccount = (loan != null && appSettings.accounts.any((a) => a.name == loan.account))
        ? loan.account
        : appSettings.defaultAccountName;
    final TextEditingController nameController = TextEditingController(text: loan?.personName ?? '');
    final TextEditingController amountController = TextEditingController(text: loan != null ? loan.amount.toString() : '');

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateModal) {
            return AlertDialog(
              title: Text(appSettings.translate(loan == null ? 'Add New Loan / Debt' : 'Edit Loan / Debt')),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: loanType == 'Given' ? Colors.green : Theme.of(context).cardColor),
                            onPressed: () => setStateModal(() => loanType = 'Given'),
                            child: Text(appSettings.translate('Given'), style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: loanType == 'Taken' ? Colors.red : Theme.of(context).cardColor),
                            onPressed: () => setStateModal(() => loanType = 'Taken'),
                            child: Text(appSettings.translate('Taken'), style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedAccount,
                      dropdownColor: Theme.of(context).cardColor,
                      decoration: InputDecoration(
                        labelText: appSettings.translate('Select Account'),
                        border: const OutlineInputBorder(),
                      ),
                      items: appSettings.accounts
                          .map((acc) => DropdownMenuItem(
                                value: acc.name,
                                child: Text(appSettings.translate(acc.name)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setStateModal(() => selectedAccount = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: appSettings.translate('Person Name'), border: const OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.translate('Cancel'))),
                ElevatedButton(
                  onPressed: () {
                    if (nameController.text.isNotEmpty && amountController.text.isNotEmpty) {
                      double amt = double.tryParse(amountController.text) ?? 0.0;
                      if (loan == null) {
                        appSettings.addLoanWithAccount(LoanItem(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          personName: nameController.text.trim(),
                          amount: amt,
                          type: loanType,
                          account: selectedAccount,
                          date: DateTime.now(),
                        ));
                      } else {
                        appSettings.updateLoanWithAccount(
                          loan.id,
                          nameController.text.trim(),
                          amt,
                          loanType,
                          selectedAccount,
                        );
                      }
                      Navigator.pop(ctx);
                      setState(() {});
                    }
                  },
                  child: Text(appSettings.translate('Save')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;

    var filteredLoans = appSettings.loans.where((loan) {
      if (selectedFilter == 'Given') return loan.type == 'Given' && !loan.isPaid;
      if (selectedFilter == 'Taken') return loan.type == 'Taken' && !loan.isPaid;
      if (selectedFilter == 'Paid') return loan.isPaid;
      return true;
    }).toList();

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Loan & Debt')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              tooltip: 'Hide / Show Amounts',
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showPageDownloadMenu(context, offset, ReportKind.loan);
                },
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort Loans',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showStandardSortMenu(context, offset, (val) {
                    appSettings.sortLoans(val);
                    setState(() {});
                  });
                },
              ),
            ),
          ],
        ),
        drawer: const AppDrawer(),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF38BDF8), width: 1),
                ),
                child: Column(
                  children: [
                    Text(appSettings.translate('Current Balance'), style: const TextStyle(color: Colors.grey, fontSize: 14)),
                    const SizedBox(height: 6),
                    Text(
                      appSettings.formatAmount(appSettings.getLoanCurrentBalance(), screenKey, suffix: ' $curr'),
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black,
                      ),
                    ),
                    const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(color: Colors.grey)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.arrow_downward, size: 14, color: Colors.green),
                                const SizedBox(width: 4),
                                Text(appSettings.translate('Given'), style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              appSettings.formatAmount(appSettings.getTotalGiven(), screenKey, suffix: ' $curr'),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                            ),
                          ],
                        ),
                        Container(height: 30, width: 1, color: Colors.grey),
                        Column(
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.arrow_upward, size: 14, color: Colors.redAccent),
                                const SizedBox(width: 4),
                                Text(appSettings.translate('Taken'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              appSettings.formatAmount(appSettings.getTotalTaken(), screenKey, suffix: ' $curr'),
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.redAccent),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: ['All', 'Given', 'Taken', 'Paid'].map((filter) {
                  bool isSelected = selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(appSettings.translate(filter)),
                      selected: isSelected,
                      selectedColor: const Color(0xFF10B981),
                      backgroundColor: Theme.of(context).cardColor,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey),
                      onSelected: (val) => setState(() => selectedFilter = filter),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(appSettings.translate('Loan List'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filteredLoans.isEmpty
                    ? Center(child: Text(appSettings.translate('No loans found'), style: const TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: filteredLoans.length,
                        itemBuilder: (context, index) {
                          final loan = filteredLoans[index];
                          bool isGiven = loan.type == 'Given';

                          return Card(
                            color: Theme.of(context).cardColor,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isGiven ? Colors.green : Colors.red).withOpacity(0.2),
                                child: Icon(isGiven ? Icons.arrow_upward : Icons.arrow_downward, color: isGiven ? Colors.green : Colors.red),
                              ),
                              title: Text(
                                loan.personName,
                                style: TextStyle(fontWeight: FontWeight.bold, decoration: loan.isPaid ? TextDecoration.lineThrough : null),
                              ),
                              subtitle: Text(
                                '${appSettings.translate(loan.type)} (${appSettings.translate(loan.account)}) - ${appSettings.formatDateTimeDisplay(loan.date)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    appSettings.formatAmount(loan.amount, screenKey, prefix: '$curr '),
                                    style: TextStyle(color: isGiven ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold),
                                  ),
                                  Checkbox(
                                    value: loan.isPaid,
                                    activeColor: const Color(0xFF10B981),
                                    onChanged: (val) {
                                      appSettings.toggleLoanStatus(loan.id);
                                      setState(() {});
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                                    onPressed: () => _showAddEditLoanDialog(context, loan: loan),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                                    onPressed: () {
                                      showLocalizedDeleteDialog(
                                        context: context,
                                        isImportant: true,
                                        itemName: loan.personName,
                                        onDeleteConfirmed: () {
                                          appSettings.removeLoanById(loan.id);
                                          setState(() {});
                                        },
                                      );
                                    },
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
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddEditLoanDialog(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// ----------------- All Transactions Screen -----------------
class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() => _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  static const String screenKey = 'transactions_screen';
  String searchQuery = '';
  String filterType = 'All';

  void _showAddEditTransactionDialog(BuildContext context, {TransactionItem? txn}) {
    String transactionType = txn?.type ?? 'Expense';
    String selectedCategory = (txn != null && appSettings.categories.contains(txn.category))
        ? txn.category
        : appSettings.categories[0];
    String selectedAccount = (txn != null && appSettings.accounts.any((a) => a.name == txn.account))
        ? txn.account
        : appSettings.defaultAccountName;

    final TextEditingController amountController = TextEditingController(text: txn != null ? txn.amount.toString() : '');
    final TextEditingController descController = TextEditingController(text: txn?.description ?? '');

    bool revealDropdownBalances = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appSettings.translate(txn == null ? 'Add New Transaction' : 'Edit Transaction'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: transactionType == 'Income' ? Colors.green : Theme.of(context).cardColor),
                            onPressed: () => setStateModal(() => transactionType = 'Income'),
                            child: Text(appSettings.translate('Cash In')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: transactionType == 'Expense' ? Colors.red : Theme.of(context).cardColor),
                            onPressed: () => setStateModal(() => transactionType = 'Expense'),
                            child: Text(appSettings.translate('Cash Out')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedAccount,
                      isExpanded: true,
                      dropdownColor: Theme.of(context).cardColor,
                      decoration: InputDecoration(labelText: appSettings.translate('Account'), border: const OutlineInputBorder()),
                      selectedItemBuilder: (context) {
                        return appSettings.accounts.map((acc) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Text(appSettings.translate(acc.name), overflow: TextOverflow.ellipsis),
                          );
                        }).toList();
                      },
                      items: appSettings.accounts.map((acc) {
                        double accBal = appSettings.getAccountBalance(acc.name);
                        final balText = revealDropdownBalances
                            ? '${appSettings.currency} ${appSettings.localizeNumber(accBal)}'
                            : '••••••';
                        return DropdownMenuItem(
                          value: acc.name,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text(appSettings.translate(acc.name), overflow: TextOverflow.ellipsis)),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    balText,
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => setStateModal(() => revealDropdownBalances = !revealDropdownBalances),
                                    child: Icon(
                                      revealDropdownBalances ? Icons.visibility : Icons.visibility_off,
                                      size: 16,
                                      color: const Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setStateModal(() => selectedAccount = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      dropdownColor: Theme.of(context).cardColor,
                      decoration: InputDecoration(labelText: appSettings.translate('Categories'), border: const OutlineInputBorder()),
                      items: appSettings.categories.map((cat) => DropdownMenuItem(value: cat, child: Text(appSettings.translate(cat)))).toList(),
                      onChanged: (val) {
                        if (val != null) setStateModal(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: appSettings.translate('Amount'), border: const OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descController,
                      decoration: InputDecoration(labelText: appSettings.translate('Description'), border: const OutlineInputBorder()),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        onPressed: () {
                          if (amountController.text.isNotEmpty) {
                            double amount = double.tryParse(amountController.text) ?? 0.0;
                            if (txn == null) {
                              appSettings.addTransaction(TransactionItem(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                type: transactionType,
                                account: selectedAccount,
                                category: selectedCategory,
                                amount: amount,
                                description: descController.text.trim(),
                                date: DateTime.now(),
                              ));
                            } else {
                              appSettings.updateTransactionById(
                                txn.id,
                                TransactionItem(
                                  id: txn.id,
                                  type: transactionType,
                                  account: selectedAccount,
                                  category: selectedCategory,
                                  amount: amount,
                                  description: descController.text.trim(),
                                  date: txn.date,
                                  linkedLoanId: txn.linkedLoanId,
                                ),
                              );
                            }
                            Navigator.pop(ctx);
                            setState(() {});
                          }
                        },
                        child: Text(appSettings.translate('Save'), style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filter Transactions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['All', 'Income', 'Expense'].map((type) {
            return ListTile(
              title: Text(type),
              onTap: () {
                setState(() => filterType = type);
                Navigator.pop(ctx);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;

    var list = appSettings.transactions.where((txn) {
      bool matchesSearch = txn.category.toLowerCase().contains(searchQuery.toLowerCase()) ||
          txn.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
          txn.account.toLowerCase().contains(searchQuery.toLowerCase());
      if (filterType == 'Income') return matchesSearch && txn.type == 'Income';
      if (filterType == 'Expense') return matchesSearch && txn.type == 'Expense';
      return matchesSearch;
    }).toList();

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('All Transactions')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              tooltip: 'Hide / Show Amounts',
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showPageDownloadMenu(context, offset, ReportKind.transactions);
                },
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort Transactions',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showStandardSortMenu(context, offset, (val) {
                    appSettings.sortTransactions(val);
                    setState(() {});
                  });
                },
              ),
            ),
          ],
        ),
        drawer: const AppDrawer(),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (val) => setState(() => searchQuery = val),
                      decoration: InputDecoration(
                        hintText: appSettings.translate('Search (note, category)...'),
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: Theme.of(context).cardColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => _showFilterDialog(context),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.filter_list, color: Color(0xFF10B981)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('No transactions found', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final txn = list[index];
                          bool isIncome = txn.type == 'Income';

                          return Card(
                            color: Theme.of(context).cardColor,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: (isIncome ? Colors.green : Colors.red).withOpacity(0.2),
                                child: Icon(isIncome ? Icons.add : Icons.remove, color: isIncome ? Colors.green : Colors.red),
                              ),
                              title: Text(
                                '${appSettings.translate(txn.category)} (${appSettings.translate(txn.account)})',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text('${appSettings.translate(txn.description)}\n${appSettings.formatDateTimeDisplay(txn.date)}'),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    appSettings.formatAmount(txn.amount, screenKey, prefix: '${isIncome ? '+' : '-'} $curr '),
                                    style: TextStyle(color: isIncome ? Colors.green : Colors.redAccent, fontWeight: FontWeight.bold),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                                    onPressed: () => _showAddEditTransactionDialog(context, txn: txn),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                                    onPressed: () {
                                      showLocalizedDeleteDialog(
                                        context: context,
                                        isImportant: true,
                                        itemName: txn.category,
                                        onDeleteConfirmed: () {
                                          appSettings.removeTransactionById(txn.id);
                                          setState(() {});
                                        },
                                      );
                                    },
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
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF10B981),
          onPressed: () => _showAddEditTransactionDialog(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }
}

// ----------------- Reports & Analysis Screen -----------------
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const String screenKey = 'reports_screen';
  bool isSortedAscending = true;
  String currentFilterMode = 'This Month';

  @override
  Widget build(BuildContext context) {
    String curr = appSettings.currency;
    double income = appSettings.getTotalIncome();
    double expense = appSettings.getTotalExpense();
    double budget = appSettings.monthlyBudget;
    double progress = budget > 0 ? (expense / budget).clamp(0.0, 1.0) : 0.0;

    List<int> years = List.generate(110, (index) => 1990 + index);

    Map<String, double> categoryExpenses = {};
    for (var txn in appSettings.getFilteredTransactions()) {
      if (txn.type == 'Expense') {
        categoryExpenses[txn.category] = (categoryExpenses[txn.category] ?? 0.0) + txn.amount;
      }
    }

    var categoryList = categoryExpenses.entries.toList();
    if (isSortedAscending) {
      categoryList.sort((a, b) => a.value.compareTo(b.value));
    } else {
      categoryList.sort((a, b) => b.value.compareTo(a.value));
    }

    return AnimatedBuilder(
      animation: appSettings,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(appSettings.translate('Reports & Analysis')),
          actions: [
            IconButton(
              icon: Icon(appSettings.isScreenHidden(screenKey) ? Icons.visibility_off : Icons.visibility),
              tooltip: 'Hide / Show Amounts',
              onPressed: () => appSettings.toggleScreenHide(screenKey),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.download),
                tooltip: 'Download',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showPageDownloadMenu(context, offset, ReportKind.statement);
                },
              ),
            ),
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.sort),
                tooltip: 'Sort Categories',
                onPressed: () {
                  final RenderBox box = ctx.findRenderObject() as RenderBox;
                  final offset = box.localToGlobal(Offset.zero);
                  showStandardSortMenu(context, offset, (val) {
                    setState(() => isSortedAscending = val.contains('Small-Large') || val.contains('A-Z') || val.contains('Old-New'));
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Report Sorted by: $val')));
                  });
                },
              ),
            ),
          ],
        ),
        drawer: const AppDrawer(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(appSettings.translate('This Month')),
                      selected: currentFilterMode == 'This Month',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) {
                        setState(() {
                          currentFilterMode = 'This Month';
                          appSettings.setTimeFilter('This Month');
                          appSettings.setMonthYear(DateTime.now().month, DateTime.now().year);
                        });
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Months')),
                      selected: currentFilterMode == 'Custom Months',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) => setState(() => currentFilterMode = 'Custom Months'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Years')),
                      selected: currentFilterMode == 'Custom Years',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) => setState(() => currentFilterMode = 'Custom Years'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(appSettings.translate('Custom Range')),
                      selected: currentFilterMode == 'Custom Range',
                      selectedColor: const Color(0xFF10B981),
                      onSelected: (val) => setState(() {
                        currentFilterMode = 'Custom Range';
                        appSettings.setTimeFilter('Custom Range');
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (currentFilterMode == 'Custom Months' || currentFilterMode == 'This Month')
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: appSettings.selectedMonthIndex,
                        dropdownColor: Theme.of(context).cardColor,
                        decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: List.generate(12, (i) => DropdownMenuItem(value: i + 1, child: Text(appSettings.getLocalizedMonth(i + 1)))),
                        onChanged: (val) {
                          if (val != null) setState(() => appSettings.setMonthYear(val, appSettings.selectedYear));
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: appSettings.selectedYear,
                        dropdownColor: Theme.of(context).cardColor,
                        decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                        items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => appSettings.setMonthYear(appSettings.selectedMonthIndex, val));
                        },
                      ),
                    ),
                  ],
                ),
              if (currentFilterMode == 'Custom Years')
                DropdownButtonFormField<int>(
                  value: appSettings.selectedYear,
                  dropdownColor: Theme.of(context).cardColor,
                  decoration: InputDecoration(labelText: appSettings.translate('Year'), border: const OutlineInputBorder()),
                  items: years.map((y) => DropdownMenuItem(value: y, child: Text(appSettings.localizeNumber(y)))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => appSettings.setMonthYear(appSettings.selectedMonthIndex, val));
                  },
                ),
              if (currentFilterMode == 'Custom Range')
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: appSettings.customStartDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                            locale: const Locale('en', 'US'),
                          );
                          if (picked != null) {
                            appSettings.setCustomDateRange(picked, appSettings.customEndDate ?? picked);
                            setState(() {});
                          }
                        },
                        child: AbsorbPointer(
                          child: TextField(
                            controller: TextEditingController(
                              text: appSettings.customStartDate != null
                                  ? appSettings.localizeNumber(appSettings.customStartDate.toString().substring(0, 10))
                                  : appSettings.translate('Start Date'),
                            ),
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: appSettings.translate('Start Date'),
                              suffixIcon: const Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: appSettings.customEndDate ?? DateTime.now(),
                            firstDate: DateTime(1990),
                            lastDate: DateTime(2100),
                            locale: const Locale('en', 'US'),
                          );
                          if (picked != null) {
                            appSettings.setCustomDateRange(appSettings.customStartDate ?? picked, picked);
                            setState(() {});
                          }
                        },
                        child: AbsorbPointer(
                          child: TextField(
                            controller: TextEditingController(
                              text: appSettings.customEndDate != null
                                  ? appSettings.localizeNumber(appSettings.customEndDate.toString().substring(0, 10))
                                  : appSettings.translate('End Date'),
                            ),
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: appSettings.translate('End Date'),
                              suffixIcon: const Icon(Icons.calendar_today, size: 18),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appSettings.translate('Monthly Budget Overview'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      '${appSettings.translate('Budget:')} ${appSettings.formatAmount(budget, screenKey, suffix: ' $curr')} | ${appSettings.translate('Spent:')} ${appSettings.formatAmount(expense, screenKey, suffix: ' $curr')}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: progress, color: const Color(0xFF10B981), backgroundColor: Colors.white12),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${appSettings.translate('Total Income:')} ${appSettings.formatAmount(income, screenKey, suffix: ' $curr')}',
                          style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${appSettings.translate('Total Expense:')} ${appSettings.formatAmount(expense, screenKey, suffix: ' $curr')}',
                          style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(appSettings.translate('Expense Categories'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton.icon(
                    onPressed: () => setState(() => isSortedAscending = !isSortedAscending),
                    icon: const Icon(Icons.sort, size: 16, color: Color(0xFF10B981)),
                    label: Text(
                      isSortedAscending ? appSettings.translate('Sort: Low-High') : appSettings.translate('Sort: High-Low'),
                      style: const TextStyle(color: Color(0xFF10B981), fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              categoryList.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No expense data available', style: TextStyle(color: Colors.grey))))
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categoryList.length,
                      itemBuilder: (context, index) {
                        var entry = categoryList[index];
                        double catProgress = expense > 0 ? (entry.value / expense).clamp(0.0, 1.0) : 0.0;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(10)),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(appSettings.translate(entry.key), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(
                                    appSettings.formatAmount(entry.value, screenKey, suffix: ' $curr'),
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(value: catProgress, color: Colors.orangeAccent, backgroundColor: Colors.white12),
                            ],
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------- Profile & Settings Screen -----------------
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source, Function(String) onPicked) async {
    try {
      final XFile? image = await _picker.pickImage(source: source, imageQuality: 75);
      if (image != null) {
        onPicked(image.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick image: $e')),
        );
      }
    }
  }

  void _showEditProfileDialog(BuildContext context) {
    final nameC = TextEditingController(text: appSettings.profileName);
    final emailC = TextEditingController(text: appSettings.profileEmail);
    final mobileC = TextEditingController(text: appSettings.profileMobile);
    final dobC = TextEditingController(text: appSettings.profileBirthDate);
    String gender = appSettings.profileGender;
    String tempImgPath = appSettings.profileImagePath;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(appSettings.translate('Edit Profile')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    showModalBottomSheet(
                      context: ctx,
                      builder: (bCtx) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.photo_camera),
                              title: const Text('Take a photo (Camera)'),
                              onTap: () {
                                Navigator.pop(bCtx);
                                _pickImage(ImageSource.camera, (path) {
                                  setStateDialog(() => tempImgPath = path);
                                });
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.photo_library),
                              title: const Text('Choose from gallery'),
                              onTap: () {
                                Navigator.pop(bCtx);
                                _pickImage(ImageSource.gallery, (path) {
                                  setStateDialog(() => tempImgPath = path);
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: const Color(0xFF10B981).withOpacity(0.2),
                        backgroundImage: tempImgPath.isNotEmpty ? FileImage(File(tempImgPath)) : null,
                        child: tempImgPath.isEmpty ? const Icon(Icons.person, size: 42, color: Color(0xFF10B981)) : null,
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameC,
                  decoration: InputDecoration(labelText: appSettings.translate('Name'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailC,
                  decoration: InputDecoration(labelText: appSettings.translate('Email'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: gender,
                  dropdownColor: Theme.of(context).cardColor,
                  decoration: InputDecoration(labelText: appSettings.translate('Gender'), border: const OutlineInputBorder()),
                  items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(appSettings.translate(g)))).toList(),
                  onChanged: (val) {
                    if (val != null) setStateDialog(() => gender = val);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: dobC,
                  decoration: InputDecoration(labelText: appSettings.translate('Birth Date (DD-MM-YYYY)'), border: const OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mobileC,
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
                  name: nameC.text.trim(),
                  email: emailC.text.trim(),
                  gender: gender,
                  birthDate: dobC.text.trim(),
                  mobile: mobileC.text.trim(),
                  imagePath: tempImgPath,
                );
                Navigator.pop(ctx);
                setState(() {});
              },
              child: Text(appSettings.translate('Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _showPrivacySecuritySheet(BuildContext context) {
    final pinC = TextEditingController(