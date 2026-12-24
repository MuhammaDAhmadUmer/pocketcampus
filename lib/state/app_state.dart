import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

/// Single source of truth for the app (plain ChangeNotifier).
///
/// Accounts, profile, transactions, goals and study tasks are kept
/// under `users/{uid}` and streamed into the UI, so every screen
/// always shows the latest data for the signed-in account.
/// A new account starts empty. On-device preferences are limited to
/// the theme choice and whether the welcome tour has been seen.
class AppState extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.system;

  /// True once the initial login state is known (splash stays up until then).
  bool authReady = false;

  /// True once account data has started arriving.
  bool connected = false;

  /// Whether the welcome tour has been completed on this device.
  bool onboardingSeen = true;
  bool loading = false;
  String? error;

  AppUser? user;
  List<MoneyTransaction> transactions = [];
  List<StudyTask> tasks = [];
  List<SavingsGoal> goals = [];

  // Lazily resolved so constructing AppState (e.g. in tests) is safe
  // before the app has finished starting up.
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  final List<StreamSubscription<dynamic>> _dataSubs = [];
  String? _uid;

  bool get isLoggedIn => user != null;

  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

  Future<void> completeOnboarding() async {
    onboardingSeen = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboardingSeen', true);
    } catch (_) {
      // Preference only; the tour may show again next launch.
    }
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dark = prefs.getBool('darkMode');
      if (dark != null) themeMode = dark ? ThemeMode.dark : ThemeMode.light;
      onboardingSeen = prefs.getBool('onboardingSeen') ?? false;
    } catch (_) {
      // Storage unavailable — theme just won't persist.
    }
    _authSub = _auth.authStateChanges().listen(
      _onAuthChanged,
      onError: (Object e) {
        authReady = true;
        error = 'Could not check your login. Check your internet.';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelDataSubs();
    super.dispose();
  }

  // ---------- derived numbers ----------
  List<MoneyTransaction> get _thisMonth {
    final now = DateTime.now();
    return transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .toList();
  }

  double get balance => transactions.fold(
      0.0, (sum, t) => sum + (t.isIncome ? t.amount : -t.amount));
  double get monthIncome => _thisMonth
      .where((t) => t.isIncome)
      .fold(0.0, (s, t) => s + t.amount);
  double get monthExpense => _thisMonth
      .where((t) => !t.isIncome)
      .fold(0.0, (s, t) => s + t.amount);
  double get budget => user?.monthlyBudget ?? 30000;
  double get budgetProgress =>
      budget <= 0 ? 0 : (monthExpense / budget).clamp(0.0, 1.0);

  List<StudyTask> get todayTasks => tasks
      .where((t) => isSameDay(t.dueDate, DateTime.now()) && !t.completed)
      .toList();

  /// Last 7 days of spending, oldest first: (label, amount).
  List<(String, double)> get weeklySpending {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = DateTime(now.year, now.month, now.day - (6 - i));
      final total = transactions
          .where((t) => !t.isIncome && isSameDay(t.date, day))
          .fold(0.0, (s, t) => s + t.amount);
      return (days[day.weekday - 1], total);
    });
  }

  /// Expense total per category this month, biggest first.
  List<(String, double)> get categoryBreakdown {
    final map = <String, double>{};
    for (final t in _thisMonth.where((t) => !t.isIncome)) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final list = map.entries.map((e) => (e.key, e.value)).toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  // ---------- account data paths ----------
  DocumentReference<Map<String, dynamic>> get _profileRef =>
      _db.collection('users').doc(_uid);
  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _profileRef.collection(name);

  // ---------- auth ----------
  void _onAuthChanged(User? firebaseUser) {
    authReady = true;
    _cancelDataSubs();
    if (firebaseUser == null) {
      _uid = null;
      user = null;
      transactions = [];
      tasks = [];
      goals = [];
      connected = false;
      notifyListeners();
      return;
    }
    _uid = firebaseUser.uid;
    // Show the account immediately; the profile document stream below
    // fills in university/budget a moment later.
    user = AppUser(
      id: firebaseUser.uid,
      name: firebaseUser.displayName ?? 'Student',
      email: firebaseUser.email ?? '',
    );
    transactions = [];
    tasks = [];
    goals = [];
    _listenToData(firebaseUser);
    notifyListeners();
  }

  void _cancelDataSubs() {
    for (final sub in _dataSubs) {
      sub.cancel();
    }
    _dataSubs.clear();
  }

  /// Attach listeners for the profile and its three collections.
  void _listenToData(User firebaseUser) {
    final uid = firebaseUser.uid;
    bool stillCurrent() => _uid == uid;

    _dataSubs.add(_profileRef.snapshots().listen(
      (snap) {
        if (!stillCurrent()) return;
        final data = snap.data();
        if (data == null) {
          // Account exists but no profile yet (first sign-in, or the
          // registration write is still in flight). Create a starter
          // profile; registration overwrites it with the details
          // entered on the sign-up form.
          _profileRef.set({
            'name': firebaseUser.displayName ?? 'Student',
            'email': firebaseUser.email ?? '',
            'university': '',
            'monthlyBudget': 30000,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true)).catchError((Object _) {});
          return;
        }
        user = AppUser.fromFirestore(uid, data);
        connected = true;
        notifyListeners();
      },
      onError: (Object e) => _onDataError(e),
    ));

    _dataSubs.add(_col('transactions')
        .orderBy('date', descending: true)
        .snapshots()
        .listen(
      (snap) {
        if (!stillCurrent()) return;
        transactions = snap.docs
            .map((d) => MoneyTransaction.fromFirestore(d.id, d.data()))
            .toList();
        connected = true;
        notifyListeners();
      },
      onError: (Object e) => _onDataError(e),
    ));

    _dataSubs.add(_col('goals').orderBy('createdAt').snapshots().listen(
      (snap) {
        if (!stillCurrent()) return;
        goals = snap.docs
            .map((d) => SavingsGoal.fromFirestore(d.id, d.data()))
            .toList();
        connected = true;
        notifyListeners();
      },
      onError: (Object e) => _onDataError(e),
    ));

    _dataSubs.add(_col('studyTasks').orderBy('dueDate').snapshots().listen(
      (snap) {
        if (!stillCurrent()) return;
        tasks = snap.docs
            .map((d) => StudyTask.fromFirestore(d.id, d.data()))
            .toList();
        connected = true;
        notifyListeners();
      },
      onError: (Object e) => _onDataError(e),
    ));
  }

  void _onDataError(Object e) {
    connected = false;
    error = 'Something went wrong. Please try again.';
    notifyListeners();
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'That email address looks invalid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'email-already-in-use':
        return 'An account with this email already exists — try logging in.';
      case 'weak-password':
        return 'Password is too weak — use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a bit and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your network and retry.';
      case 'operation-not-allowed':
        return 'This sign-in method is not available right now.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  Future<bool> login(String email, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      // authStateChanges() fires and loads the account + data.
      return true;
    } on FirebaseAuthException catch (e) {
      error = _authErrorMessage(e);
      return false;
    } catch (_) {
      error = 'Login failed. Check your internet and try again.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> register(String name, String email, String password,
      String university,
      {double? monthlyBudget}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      final firebaseUser = credential.user!;
      await firebaseUser.updateDisplayName(name);
      // The account's own profile document. Subcollections start
      // empty — no sample data is ever added to a real account.
      await _db.collection('users').doc(firebaseUser.uid).set({
        'name': name,
        'email': email,
        'university': university,
        'monthlyBudget': monthlyBudget ?? 30000,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseAuthException catch (e) {
      error = _authErrorMessage(e);
      return false;
    } catch (_) {
      error = 'Registration failed. Check your internet and try again.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Send a password-reset email.
  Future<bool> sendPasswordReset(String email) async {
    error = null;
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      error = _authErrorMessage(e);
      notifyListeners();
      return false;
    } catch (_) {
      error = 'Could not send the reset email. Try again.';
      notifyListeners();
      return false;
    }
  }

  /// Continue with Google. Creates the profile on first sign-in;
  /// returning users go straight to their account.
  /// Returns true on success, false on cancel or error.
  Future<bool> signInWithGoogle() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return false; // user cancelled
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final result = await _auth.signInWithCredential(credential);
      final account = result.user;
      if (account != null) {
        final ref = _db.collection('users').doc(account.uid);
        final snap = await ref.get();
        if (!snap.exists) {
          await ref.set({
            'name': account.displayName ?? googleUser.displayName ?? 'Student',
            'email': account.email ?? googleUser.email,
            'university': '',
            'monthlyBudget': 30000,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'account-exists-with-different-credential') {
        error = 'An account with this email already exists. '
            'Sign in with your password instead.';
      } else {
        error = _authErrorMessage(e);
      }
      return false;
    } catch (_) {
      error = 'Could not sign in with Google. Please try again.';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    // Clear the Google session too, so the account picker shows
    // next time instead of silently reusing the same account.
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _auth.signOut();
  }

  /// Screens update on their own; pull-to-refresh just gives the
  /// spinner a brief moment so the gesture feels responsive.
  Future<void> refresh() =>
      Future<void>.delayed(const Duration(milliseconds: 300));

  /// Edit display name / university / monthly budget.
  /// The profile listener refreshes the UI after the write.
  Future<bool> updateProfile({
    String? name,
    String? university,
    double? monthlyBudget,
  }) async {
    if (_uid == null) return false;
    try {
      await _profileRef.update({
        if (name != null) 'name': name,
        if (university != null) 'university': university,
        if (monthlyBudget != null) 'monthlyBudget': monthlyBudget,
      });
      if (name != null) {
        await _auth.currentUser?.updateDisplayName(name);
      }
      return true;
    } catch (_) {
      error = 'Could not save. Check your internet and try again.';
      notifyListeners();
      return false;
    }
  }

  // ---------- transactions ----------
  Future<void> addTransaction(MoneyTransaction tx) async {
    if (_uid == null) return;
    await _col('transactions').add({
      ...tx.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  MoneyTransaction buildTransaction({
    required TxType type,
    required double amount,
    required String category,
    required String note,
    required DateTime date,
  }) =>
      MoneyTransaction(
          id: '',
          type: type,
          amount: amount,
          category: category,
          note: note,
          date: date);

  /// Save an edited transaction (same document id, new values).
  Future<void> updateTransaction(MoneyTransaction tx) async {
    if (_uid == null) return;
    await _col('transactions').doc(tx.id).update(tx.toFirestore());
  }

  Future<void> deleteTransaction(String id) async {
    if (_uid == null) return;
    await _col('transactions').doc(id).delete();
  }

  // ---------- study tasks ----------
  Future<void> addTask(StudyTask task) async {
    if (_uid == null) return;
    await _col('studyTasks').add({
      ...task.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  StudyTask buildTask({
    required String title,
    required String subject,
    required Priority priority,
    required DateTime dueDate,
  }) =>
      StudyTask(
          id: '',
          title: title,
          subject: subject,
          priority: priority,
          dueDate: dueDate);

  /// Save an edited study task (title/subject/priority/due date).
  Future<void> updateTask(StudyTask task) async {
    if (_uid == null) return;
    await _col('studyTasks').doc(task.id).update(task.toFirestore());
  }

  Future<void> toggleTask(StudyTask task) async {
    if (_uid == null) return;
    await _col('studyTasks')
        .doc(task.id)
        .update({'completed': !task.completed});
  }

  Future<void> deleteTask(String id) async {
    if (_uid == null) return;
    await _col('studyTasks').doc(id).delete();
  }

  // ---------- goals ----------
  Future<void> addGoal(SavingsGoal goal) async {
    if (_uid == null) return;
    await _col('goals').add({
      ...goal.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  SavingsGoal buildGoal({
    required String title,
    required double target,
    required String emoji,
    double saved = 0,
  }) =>
      SavingsGoal(
          id: '',
          title: title,
          targetAmount: target,
          savedAmount: saved,
          emoji: emoji);

  /// Save an edited goal (title/target/saved/emoji).
  Future<void> updateGoal(SavingsGoal goal) async {
    if (_uid == null) return;
    await _col('goals').doc(goal.id).update(goal.toFirestore());
  }

  Future<void> addToGoal(SavingsGoal goal, double amount) async {
    if (_uid == null) return;
    await _col('goals')
        .doc(goal.id)
        .update({'savedAmount': FieldValue.increment(amount)});
  }

  Future<void> deleteGoal(String id) async {
    if (_uid == null) return;
    await _col('goals').doc(id).delete();
  }

  // ---------- settings ----------
  Future<void> setDarkMode(bool dark) async {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('darkMode', dark);
    } catch (_) {
      // Storage unavailable — theme just won't persist.
    }
    notifyListeners();
  }
}

/// InheritedWidget wrapper so screens can do AppStateScope.of(context).
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found');
    return scope!.notifier!;
  }
}
