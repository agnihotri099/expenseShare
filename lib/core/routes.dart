import 'package:material_ui/material_ui.dart';
import '../models/app_user.dart';
import '../screens/splash_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/login_screen.dart';
import '../screens/auth_screens.dart';
import '../screens/verify_email_screen.dart';
import '../screens/profile_setup_screen.dart';
import '../screens/home_screen.dart';
import '../screens/friends_screens.dart';
import '../screens/groups_screens.dart';
import '../screens/expense_screens.dart';
import '../screens/money_screens.dart';
import '../screens/activity_screens.dart';
import '../screens/account_screens.dart';
class Routes {
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const forgot = '/forgot-password';
  static const verifyEmail = '/verify-email';
  static const setupProfile = '/setup-profile';
  static const home = '/home';
  static const addFriend = '/add-friend';
  static const createGroup = '/create-group';
  static const groupDetails = '/group-details';
  static const groupMembers = '/group-members';
  static const addExpense = '/add-expense';
  static const paidBy = '/paid-by';
  static const selectParticipants = '/select-participants';
  static const splitExpense = '/split-expense';
  static const expenseDetails = '/expense-details';
  static const balances = '/balances';
  static const settleUp = '/settle-up';
  static const history = '/history';
  static const notifications = '/notifications';
  static const settings = '/settings';
  static const currency = '/currency';
  static const reports = '/reports';
  static const editProfile = '/edit-profile';

  static final Map<String, WidgetBuilder> table = {
    splash: (_) => const SplashScreen(),
    onboarding: (_) => const OnboardingScreen(),
    login: (_) => const LoginScreen(),
    signup: (_) => const SignupScreen(),
    forgot: (_) => const ForgotPasswordScreen(),
    verifyEmail: (_) => const VerifyEmailScreen(),
    setupProfile: (_) => const ProfileSetupScreen(),
    home: (_) => const HomeScreen(),
    addFriend: (_) => const AddFriendScreen(),
    createGroup: (_) => const CreateGroupScreen(),
    groupDetails: (_) => const GroupDetailsScreen(),
    groupMembers: (_) => const GroupMembersScreen(),
    addExpense: (_) => const AddExpenseScreen(),
    paidBy: (_) => const PaidByScreen(),
    selectParticipants: (_) => const SelectParticipantsScreen(),
    splitExpense: (_) => const ExpenseSplittingScreen(),
    expenseDetails: (_) => const ExpenseDetailsScreen(),
    balances: (_) => const BalancesScreen(),
    settleUp: (_) => const SettleUpScreen(),
    history: (_) => const TransactionHistoryScreen(),
    notifications: (_) => const NotificationsScreen(),
    settings: (_) => const SettingsScreen(),
    currency: (_) => const CurrencySettingsScreen(),
    reports: (_) => const ReportsScreen(),
    editProfile: (_) => const EditProfileScreen(),
  };

  /// Routes an authenticated (or unauthenticated) user to the correct screen.
  /// - null  → login
  /// - unverified email → verify-email
  /// - verified user without a username → mandatory username setup
  /// - otherwise → app dashboard
  static String forUser(AppUser? user) {
    if (user == null) return login;
    if (user.needsVerification) return verifyEmail;
    return user.hasUsername ? home : setupProfile;
  }
}
